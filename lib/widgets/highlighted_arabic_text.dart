import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/arabic_text_style.dart';
import '../models/highlight_position.dart';

/// Renders Arabic Quran text with the bundled MeQuran face and yellow
/// highlight spans matching the Android result cards.
class HighlightedArabicText extends StatelessWidget {
  const HighlightedArabicText({
    super.key,
    required this.text,
    this.highlights = const [],
    this.fontSize = 26,
    this.textAlign = TextAlign.right,
    this.maxLines,
  });

  final String text;
  final List<HighlightPosition> highlights;
  final double fontSize;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final style = ArabicTextStyle.of(context, fontSize: fontSize);
    final overflow = maxLines == null
        ? TextOverflow.clip
        : TextOverflow.ellipsis;

    if (highlights.isEmpty) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        textDirection: TextDirection.rtl,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final highlightColor = context.lafziColors.highlight;
    final ranges = _mergedRanges(highlights, text.length);
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, range.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: TextStyle(backgroundColor: highlightColor),
        ),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  static List<_Range> _mergedRanges(
    List<HighlightPosition> positions,
    int textLength,
  ) {
    if (textLength == 0 || positions.isEmpty) {
      return const [];
    }
    final lastIndex = textLength - 1;
    if (positions.length == 1) {
      final hp = positions.first;
      final start = (hp.start <= hp.end ? hp.start : hp.end).clamp(0, lastIndex);
      final end = (hp.start <= hp.end ? hp.end : hp.start).clamp(0, lastIndex);
      return [_Range(start, end + 1)];
    }

    final normalized = <_Range>[];
    for (final hp in positions) {
      final rawStart = hp.start <= hp.end ? hp.start : hp.end;
      final rawEnd = hp.start <= hp.end ? hp.end : hp.start;
      final start = rawStart.clamp(0, lastIndex);
      final end = rawEnd.clamp(0, lastIndex);
      normalized.add(_Range(start, end + 1));
    }
    normalized.sort((a, b) => a.start.compareTo(b.start));

    final merged = <_Range>[];
    for (final range in normalized) {
      if (merged.isEmpty || range.start > merged.last.end) {
        merged.add(range);
      } else if (range.end > merged.last.end) {
        merged[merged.length - 1] = _Range(merged.last.start, range.end);
      }
    }
    return merged;
  }
}

class _Range {
  const _Range(this.start, this.end);
  final int start;
  final int end;
}
