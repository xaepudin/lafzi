import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../data/ayat_repository.dart';
import '../data/database_service.dart';
import '../data/settings_controller.dart';
import '../models/ayat_quran.dart';
import '../widgets/highlighted_arabic_text.dart';
import '../widgets/reading_column.dart';
import '../widgets/share_ayat_sheet.dart';

class AyatDetailScreen extends StatefulWidget {
  const AyatDetailScreen({
    super.key,
    required this.initialAyatId,
    this.initialAyat,
    this.settings,
  });

  static const int ayatCount = 6236;

  final int initialAyatId;

  /// Optional already-loaded ayat passed from search results so the first
  /// frame renders immediately without blocking the navigation transition.
  final AyatQuran? initialAyat;

  final SettingsController? settings;

  @override
  State<AyatDetailScreen> createState() => _AyatDetailScreenState();
}

class _AyatDetailScreenState extends State<AyatDetailScreen> {
  static const int _maxCachedDistance = 20;

  late final PageController _pageController;
  late final AyatRepository _repository;
  final Map<int, Future<AyatQuran?>> _futureCache = {};
  final Map<int, AyatQuran?> _cache = {};

  late int _currentId;
  AyatQuran? _currentAyat;
  Animation<double>? _routeAnimation;
  bool _initialPrefetchScheduled = false;
  late double _arabicFontSize;

  @override
  void initState() {
    super.initState();
    _repository = AyatRepository(DatabaseService.instance.database);
    _currentId = widget.initialAyatId.clamp(1, AyatDetailScreen.ayatCount);
    _pageController = PageController(initialPage: _currentId - 1);
    _arabicFontSize =
        widget.settings?.arabicFontSize ??
        SettingsController.defaultArabicFontSize;
    widget.settings?.addListener(_onSettingsChanged);

    final preloaded = widget.initialAyat;
    if (preloaded != null && preloaded.id == _currentId) {
      _cache[_currentId] = preloaded;
      _futureCache[_currentId] = Future<AyatQuran?>.value(preloaded);
      _currentAyat = preloaded;
    } else {
      _resolveCurrent(prefetchImmediately: false);
    }
  }

  void _onSettingsChanged() {
    final nextSize = widget.settings?.arabicFontSize;
    if (mounted && nextSize != null && nextSize != _arabicFontSize) {
      setState(() => _arabicFontSize = nextSize);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialPrefetchScheduled) {
      return;
    }
    _initialPrefetchScheduled = true;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _prefetch(_currentId);
        }
      });
    } else {
      _routeAnimation = animation;
      animation.addStatusListener(_onRouteAnimationStatus);
    }
  }

  void _onRouteAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
      _routeAnimation = null;
      if (mounted) {
        _prefetch(_currentId);
      }
    }
  }

  @override
  void dispose() {
    widget.settings?.removeListener(_onSettingsChanged);
    _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
    _pageController.dispose();
    super.dispose();
  }

  Future<AyatQuran?> _futureFor(int ayatId) {
    return _futureCache.putIfAbsent(ayatId, () async {
      final ayat = await _repository.getAyat(
        ayatId,
        isVocal: true,
        includeMapping: false,
      );
      _cache[ayatId] = ayat;
      return ayat;
    });
  }

  void _resolveCurrent({bool prefetchImmediately = true}) {
    final id = _currentId;
    if (_cache.containsKey(id)) {
      _currentAyat = _cache[id];
      if (prefetchImmediately) {
        _prefetch(id);
      }
      return;
    }
    _currentAyat = null;
    _futureFor(id).then((ayat) {
      if (!mounted || id != _currentId) {
        return;
      }
      setState(() => _currentAyat = ayat);
      if (prefetchImmediately) {
        _prefetch(id);
      }
    });
    if (prefetchImmediately) {
      _prefetch(id);
    }
  }

  void _prefetch(int id) {
    for (final neighbour in [id - 1, id + 1]) {
      if (neighbour >= 1 && neighbour <= AyatDetailScreen.ayatCount) {
        _futureFor(neighbour);
      }
    }
    _evictDistantCache(id);
  }

  void _evictDistantCache(int centerId) {
    if (_cache.length <= _maxCachedDistance * 2) {
      return;
    }
    _cache.removeWhere((key, _) => (key - centerId).abs() > _maxCachedDistance);
    _futureCache.removeWhere(
      (key, _) => (key - centerId).abs() > _maxCachedDistance,
    );
  }

  void _onPageChanged(int index) {
    final nextId = index + 1;
    final cached = _cache.containsKey(nextId);
    setState(() {
      _currentId = nextId;
      _currentAyat = cached ? _cache[nextId] : null;
    });
    if (cached) {
      _prefetch(nextId);
    } else {
      _resolveCurrent();
    }
  }

  void _moveBy(int delta) {
    final next = _pageController.page?.round() ?? (_currentId - 1);
    final target = next + delta;
    if (target >= 0 && target < AyatDetailScreen.ayatCount) {
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _cycleFontSize() {
    final next = switch (_arabicFontSize) {
      <= 23 => 26.0,
      <= 28 => 32.0,
      _ => 22.0,
    };
    setState(() => _arabicFontSize = next);
    widget.settings?.setArabicFontSize(next);
  }

  Future<void> _copyCurrent() async {
    final ayat = _currentAyat;
    if (ayat == null) {
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: '${ayat.displayArabic}\n${ayat.ayatIndonesian}'),
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(AppStrings.copied)));
    }
  }

  Future<void> _showShareSheet() async {
    final ayat = _currentAyat;
    if (ayat == null) {
      return;
    }
    await showShareAyatSheet(context: context, ayat: ayat);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ayat = _currentAyat;
    final detailFontSize = _arabicFontSize + 2;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ayat?.surahName ?? AppStrings.appName,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (ayat != null)
              Text(
                AppStrings.ayat(ayat.ayatNo),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.ukuranHurufArab,
            onPressed: _cycleFontSize,
            icon: Icon(
              Icons.text_fields_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ),
          IconButton(
            tooltip: AppStrings.salin,
            onPressed: ayat == null ? null : _copyCurrent,
            icon: Icon(Icons.copy_rounded, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: AyatDetailScreen.ayatCount,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final ayatId = index + 1;
                if (_cache.containsKey(ayatId)) {
                  return _AyatPageContent(
                    ayat: _cache[ayatId],
                    arabicFontSize: detailFontSize,
                  );
                }
                return _AyatPage(
                  future: _futureFor(ayatId),
                  arabicFontSize: detailFontSize,
                );
              },
            ),
          ),
          _buildActionBar(context),
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: ReadingColumn(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: TextButton.icon(
                    onPressed: _currentId > 1 ? () => _moveBy(-1) : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    label: const Text(AppStrings.sebelum),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: FilledButton.tonalIcon(
                    onPressed: _currentAyat == null ? null : _showShareSheet,
                    icon: const Icon(Icons.share_outlined, size: 19),
                    label: const Text(AppStrings.bagikan),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: TextButton(
                    onPressed: _currentId < AyatDetailScreen.ayatCount
                        ? () => _moveBy(1)
                        : null,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(AppStrings.berikut),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AyatPage extends StatelessWidget {
  const _AyatPage({required this.future, required this.arabicFontSize});

  final Future<AyatQuran?> future;
  final double arabicFontSize;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AyatQuran?>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _AyatPageContent(
          ayat: snapshot.data,
          arabicFontSize: arabicFontSize,
        );
      },
    );
  }
}

class _AyatPageContent extends StatelessWidget {
  const _AyatPageContent({required this.ayat, required this.arabicFontSize});

  final AyatQuran? ayat;
  final double arabicFontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = context.lafziColors;
    final data = ayat;
    if (data == null) {
      return Center(
        child: Text(
          AppStrings.noResultTitle,
          style: theme.textTheme.bodyLarge,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: ReadingColumn(
        child: Card(
          elevation: 0,
          color: extras.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        color: extras.goldAccent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.suratAyat(
                          data.surahName,
                          data.surahNo,
                          data.ayatNo,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                HighlightedArabicText(
                  text: data.displayArabic,
                  fontSize: arabicFontSize,
                ),
                const SizedBox(height: 20),
                Divider(color: scheme.outlineVariant),
                // The detail screen always shows the translation; the
                // "Tampilkan terjemahan" setting only applies to results.
                const SizedBox(height: 16),
                Text(
                  data.ayatIndonesian,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
