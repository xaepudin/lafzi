import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kIsWeb;

import '../models/ayat_quran.dart';
import '../models/quran_text_hit.dart';
import '../search/search_scoring.dart';
import 'ayat_db.dart';

/// SQLite access for the bundled Lafzi database.
///
/// The query semantics mirror the Android DAOs; reads are batched where the
/// original issued one query per row so large result sets stay responsive.
class AyatRepository {
  AyatRepository(this._db);

  final AyatDb _db;

  static const int _maxIndexCacheEntries = 300;
  static const int _isolateDecodeThresholdChars = 16384;

  final Map<String, Map<int, List<int>>?> _vocalIndexCache = {};
  final Map<String, Map<int, List<int>>?> _nonVocalIndexCache = {};

  static const _columns = <String>[
    '_id',
    'surah_no',
    'surah_name',
    'ayat_no',
    'ayat_arabic',
    'ayat_indonesian',
    'ayat_muqathaat',
  ];

  Future<AyatQuran?> getAyat(
    int id, {
    bool isVocal = true,
    bool includeMapping = true,
  }) async {
    final rows = await _db.select(
      'SELECT ${_columnList(isVocal, includeMapping: includeMapping)} '
      'FROM ayat_quran WHERE _id = ? LIMIT 1',
      [id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return _readAyat(
      rows.first,
      isVocal: isVocal,
      includeMapping: includeMapping,
    );
  }

  /// Loads a set of ayat in chunks, returning a map keyed by row id.
  Future<Map<int, AyatQuran>> getAyatMap(
    Iterable<int> ids, {
    bool isVocal = true,
    bool includeMapping = true,
  }) async {
    final result = <int, AyatQuran>{};
    final unique = ids.toSet().toList(growable: false);
    const chunkSize = 400;

    for (var start = 0; start < unique.length; start += chunkSize) {
      final end = (start + chunkSize < unique.length)
          ? start + chunkSize
          : unique.length;
      final chunk = unique.sublist(start, end);
      final placeholders = List.filled(chunk.length, '?').join(',');
      final rows = await _db.select(
        'SELECT ${_columnList(isVocal, includeMapping: includeMapping)} '
        'FROM ayat_quran WHERE _id IN ($placeholders)',
        chunk,
      );
      for (final row in rows) {
        final ayat = _readAyat(
          row,
          isVocal: isVocal,
          includeMapping: includeMapping,
        );
        result[ayat.id] = ayat;
      }
    }
    return result;
  }

  /// Fetches posting lists for [terms] in a single batched query, decoding
  /// large JSON batches off the UI isolate on native platforms and caching hot
  /// terms in memory.
  Future<Map<String, Map<int, List<int>>>> getIndexPosts(
    Iterable<String> terms, {
    required bool isVocal,
  }) async {
    final unique = terms.toSet().toList(growable: false);
    if (unique.isEmpty) {
      return const {};
    }

    final cache = isVocal ? _vocalIndexCache : _nonVocalIndexCache;
    final missing = <String>[];
    for (final term in unique) {
      if (!cache.containsKey(term)) {
        missing.add(term);
      }
    }

    if (missing.isNotEmpty) {
      final table = isVocal ? 'vocal_index' : 'nonvocal_index';
      final rawPosts = <String, String>{};
      var totalChars = 0;
      const chunkSize = 400;

      for (var start = 0; start < missing.length; start += chunkSize) {
        final end = (start + chunkSize < missing.length)
            ? start + chunkSize
            : missing.length;
        final chunk = missing.sublist(start, end);
        final placeholders = List.filled(chunk.length, '?').join(',');
        final rows = await _db.select(
          'SELECT term, post FROM $table WHERE term IN ($placeholders)',
          chunk,
        );
        for (final row in rows) {
          final term = row['term'] as String?;
          final post = row['post'] as String?;
          if (term != null && post != null && post.isNotEmpty) {
            rawPosts[term] = post;
            totalChars += post.length;
          }
        }
      }

      final decoded = rawPosts.isEmpty
          ? const <String, Map<int, List<int>>>{}
          : (!kIsWeb && totalChars >= _isolateDecodeThresholdChars)
          ? await compute(_decodePostBatch, rawPosts)
          : _decodePostBatch(rawPosts);

      for (final term in missing) {
        _putCache(cache, term, decoded[term]);
      }
    }

    final result = <String, Map<int, List<int>>>{};
    for (final term in unique) {
      final cached = _touchCache(cache, term);
      if (cached != null) {
        result[term] = cached;
      }
    }
    return result;
  }

  Future<Map<String, List<int>>?> getIndexPost(
    String term, {
    required bool isVocal,
  }) async {
    final posts = await getIndexPosts([term], isVocal: isVocal);
    final post = posts[term];
    if (post == null) {
      return null;
    }
    return {for (final entry in post.entries) entry.key.toString(): entry.value};
  }

  static Map<int, List<int>>? _touchCache(
    Map<String, Map<int, List<int>>?> cache,
    String key,
  ) {
    if (!cache.containsKey(key)) {
      return null;
    }
    final value = cache.remove(key);
    cache[key] = value;
    return value;
  }

  static void _putCache(
    Map<String, Map<int, List<int>>?> cache,
    String key,
    Map<int, List<int>>? value,
  ) {
    cache.remove(key);
    cache[key] = value;
    while (cache.length > _maxIndexCacheEntries) {
      cache.remove(cache.keys.first);
    }
  }

  /// Port of `QuranTextDao.searchArabic`.
  Future<List<QuranTextHit>> searchArabic(String input) async {
    final reversedQuery = normalizeAndReverseArabic(input);
    if (reversedQuery.isEmpty) {
      return const [];
    }

    final rows = await _db.select(
      '''
SELECT
  docid,
  offsets(quran_text) pos,
  text_reverse text,
  ayat_quran.arabic_text_length full_length,
  ayat_quran.short_arabic_text_length short_length,
  matchinfo(quran_text, 's') subsequence
FROM quran_text
JOIN ayat_quran ON ayat_quran._id = quran_text.docid
WHERE text_reverse MATCH ?
''',
      [reversedQuery],
    );

    final results = <QuranTextHit>[];
    for (final row in rows) {
      final docId = _asInt(row['docid']);
      final text = _reverse(_asString(row['text']));
      final fullLength = _asInt(row['full_length']);
      final shortLength = _asInt(row['short_length']);
      final offsets = _asString(row['pos']);
      final matchInfo = row['subsequence'];
      final score = _firstSignedByte(matchInfo);
      final pos = _splitOffsets(offsets, fullLength, shortLength);

      results.add(
        QuranTextHit(
          docId: docId,
          text: text,
          pos: pos,
          fullLength: fullLength,
          shortLength: shortLength,
          score: score,
        ),
      );
    }

    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) {
        return byScore;
      }
      return a.docId.compareTo(b.docId);
    });
    return results;
  }

  static String _mappingColumn(bool isVocal) =>
      isVocal ? 'vocal_mapping_position' : 'nonvocal_mapping_position';

  static String _columnList(bool isVocal, {bool includeMapping = true}) =>
      includeMapping
          ? [..._columns, _mappingColumn(isVocal)].join(', ')
          : _columns.join(', ');

  AyatQuran _readAyat(
    Map<String, Object?> row, {
    required bool isVocal,
    bool includeMapping = true,
  }) {
    final mapping = includeMapping
        ? row[_mappingColumn(isVocal)] as String?
        : null;
    return AyatQuran(
      id: _asInt(row['_id']),
      surahNo: _asInt(row['surah_no']),
      surahName: _asString(row['surah_name']),
      ayatNo: _asInt(row['ayat_no']),
      ayatArabic: _asString(row['ayat_arabic']),
      ayatIndonesian: _asString(row['ayat_indonesian']),
      ayatMuqathaat: _asString(row['ayat_muqathaat']),
      mappingPositions: includeMapping ? _parseMapping(mapping) : const [],
    );
  }

  static List<int> _parseMapping(String? mapping) {
    if (mapping == null || mapping.isEmpty) {
      return const [];
    }
    final result = <int>[];
    var value = 0;
    var hasDigits = false;
    var negative = false;
    for (var i = 0; i < mapping.length; i++) {
      final code = mapping.codeUnitAt(i);
      if (code >= 0x30 && code <= 0x39) {
        value = value * 10 + (code - 0x30);
        hasDigits = true;
      } else if (code == 0x2D && !hasDigits) {
        negative = true;
      } else if (code == 0x2C) {
        if (hasDigits) {
          result.add(negative ? -value : value);
        }
        value = 0;
        hasDigits = false;
        negative = false;
      }
    }
    if (hasDigits) {
      result.add(negative ? -value : value);
    }
    return result;
  }

  /// Builds the FTS prefix query used for Arabic input, then reverses it.
  ///
  /// Tokens shorter than three characters are ignored, matching the Android
  /// implementation.
  static final RegExp _arabicBidiControls = RegExp(
    r'[\u061C\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]',
  );
  static final RegExp _arabicWhitespace = RegExp(r'\s+');

  static String normalizeAndReverseArabic(String input) {
    final cleaned = input
        .replaceAll(_arabicBidiControls, '')
        .replaceAll(_arabicWhitespace, ' ')
        .trim();
    final tokens = cleaned.split(' ');
    final buffer = StringBuffer();
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i].length > 2) {
        buffer.write('*${tokens[i]}');
        if (i != tokens.length - 1) {
          buffer.write(' ');
        }
      }
    }
    return _reverse(buffer.toString());
  }

  static String _reverse(String value) {
    return value.split('').reversed.join();
  }

  /// Port of `QuranText.splitOffsets`.
  static List<int> _splitOffsets(
    String offset,
    int fullLength,
    int shortLength,
  ) {
    final results = <int>[];
    if (offset.isEmpty) {
      return results;
    }
    final splitted = offset.split(' ');
    var biggestMinus = 0;

    for (var i = 0; i < splitted.length; i += 4) {
      final index = i + 2;
      if (index + 1 >= splitted.length) {
        break;
      }
      final originalPos = int.tryParse(splitted[index]);
      final size = int.tryParse(splitted[index + 1]);
      if (originalPos == null || size == null) {
        continue;
      }

      final adjusted =
          shortLength - originalPos - size * (fullLength / shortLength);
      var pos = adjusted.toInt();
      if (pos < biggestMinus) {
        biggestMinus = pos;
      }
      for (var j = 0; j < size; j++) {
        results.add(pos + j);
      }
    }

    if (biggestMinus < 0) {
      for (var i = 0; i < results.length; i++) {
        results[i] = results[i] - biggestMinus;
      }
    }

    return SearchScoring.longestContiguousSubsequence(results, 7);
  }

  static int _firstSignedByte(Object? blob) {
    Uint8List? bytes;
    if (blob is Uint8List) {
      bytes = blob;
    } else if (blob is List<int>) {
      bytes = Uint8List.fromList(blob);
    }
    if (bytes == null || bytes.isEmpty) {
      return 0;
    }
    final value = bytes[0];
    return value > 127 ? value - 256 : value;
  }

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _asString(Object? value) => value?.toString() ?? '';
}

/// Top-level JSON decoder for batched trigram posting lists so it can run on a
/// background isolate via [compute].
Map<String, Map<int, List<int>>> _decodePostBatch(
  Map<String, String> rawPosts,
) {
  final results = <String, Map<int, List<int>>>{};
  rawPosts.forEach((term, post) {
    final decoded = jsonDecode(post);
    if (decoded is! Map) {
      return;
    }
    final parsed = <int, List<int>>{};
    decoded.forEach((key, value) {
      final ayatId = int.tryParse(key.toString());
      if (ayatId == null || value is! List) {
        return;
      }
      parsed[ayatId] = [
        for (final item in value)
          if (item is num) item.toInt(),
      ];
    });
    results[term] = parsed;
  });
  return results;
}
