import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/arabic_text_style.dart';
import '../core/platform_capabilities.dart';
import '../data/ayat_repository.dart';
import '../data/database_service.dart';
import '../data/onboarding_store.dart';
import '../data/recent_searches_store.dart';
import '../data/settings_controller.dart';
import '../models/ayat_quran.dart';
import '../search/ayat_search_controller.dart';
import '../search/search_engine.dart';
import '../search/speech_service.dart';
import '../widgets/ayat_card.dart';
import '../widgets/example_list.dart';
import '../widgets/onboarding_overlay.dart';
import '../widgets/reading_column.dart';
import '../widgets/share_ayat_sheet.dart';
import 'about_screen.dart';
import 'ayat_detail_screen.dart';
import 'help_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int minQueryLength = 3;

  final TextEditingController _queryController = TextEditingController();
  final FocusNode _queryFocus = FocusNode();
  final OnboardingStore _onboardingStore = OnboardingStore();
  final RecentSearchesStore _recentSearchesStore = RecentSearchesStore();
  final GlobalKey _searchBarKey = GlobalKey();
  final GlobalKey _voiceKey = GlobalKey();
  final GlobalKey<ExampleListState> _examplesKey =
      GlobalKey<ExampleListState>();

  late final AyatSearchController _searchController;
  late bool _lastVocal;
  bool _hasText = false;
  bool _needsQuranFace = false;
  bool _onboardingVisible = false;
  bool _onboardingScheduled = false;
  bool _listening = false;
  bool _speechInProgress = false;
  SpeechService? _speechService;
  List<String> _recentSearches = const [];
  int? _selectedSurahNo;

  SearchStatus get _status => _searchController.status;

  @override
  void initState() {
    super.initState();
    final repository = AyatRepository(DatabaseService.instance.database);
    _searchController = AyatSearchController(SearchEngine(repository));
    _searchController.addListener(_onSearchChanged);
    _queryController.addListener(_onQueryChanged);
    _lastVocal = widget.settings.isVocal;
    widget.settings.addListener(_onSettingsChanged);
    _loadRecentSearches();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduleOnboarding();
    });
  }

  Future<void> _loadRecentSearches() async {
    final loaded = await _recentSearchesStore.load();
    if (mounted && loaded.isNotEmpty) {
      setState(() => _recentSearches = loaded);
    }
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _queryController
      ..removeListener(_onQueryChanged)
      ..dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (!mounted) {
      return;
    }
    setState(() {
      if (_status != SearchStatus.success) {
        _selectedSurahNo = null;
      } else if (_selectedSurahNo != null &&
          !_searchController.results.any((a) => a.surahNo == _selectedSurahNo)) {
        _selectedSurahNo = null;
      }
    });
  }

  void _onQueryChanged() {
    if (!mounted) {
      return;
    }
    final text = _queryController.text;
    if (text.isEmpty && _searchController.status != SearchStatus.idle) {
      _hasText = false;
      _needsQuranFace = false;
      _selectedSurahNo = null;
      _searchController.reset();
      return;
    }
    final hasText = text.isNotEmpty;
    final needsQuranFace = ArabicTextStyle.needsQuranFace(text);
    if (hasText != _hasText || needsQuranFace != _needsQuranFace) {
      setState(() {
        _hasText = hasText;
        _needsQuranFace = needsQuranFace;
      });
    }
  }

  void _onSettingsChanged() {
    if (!mounted) {
      return;
    }
    final vocal = widget.settings.isVocal;
    if (vocal != _lastVocal) {
      _lastVocal = vocal;
      final query = _queryController.text.trim();
      if (query.length >= minQueryLength) {
        _selectedSurahNo = null;
        _searchController.search(query, isVocal: vocal);
      }
    }
    setState(() {});
  }

  Future<void> _scheduleOnboarding() async {
    if (_onboardingScheduled) {
      return;
    }
    _onboardingScheduled = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) {
      return;
    }
    await _maybeShowOnboarding(force: false);
  }

  Future<void> _maybeShowOnboarding({required bool force}) async {
    if (_onboardingVisible || !mounted) {
      return;
    }
    final atStart =
        _status == SearchStatus.idle && _queryController.text.trim().isEmpty;
    if (!force && !atStart) {
      return;
    }
    if (!force && await _onboardingStore.isDone()) {
      return;
    }
    if (!mounted) {
      return;
    }

    final anchors = <OnboardingAnchor, GlobalKey>{
      OnboardingAnchor.search: _searchBarKey,
      if (PlatformCapabilities.voiceSearch && !_hasText)
        OnboardingAnchor.voice: _voiceKey,
    };
    if (atStart) {
      anchors[OnboardingAnchor.examples] = _examplesKey;
    }

    setState(() => _onboardingVisible = true);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 140),
        pageBuilder: (context, animation, secondaryAnimation) {
          return OnboardingOverlay(
            anchors: anchors,
            onFinished: () {
              _onboardingStore.markDone();
            },
            onExampleRow: (row) {
              _examplesKey.currentState?.selectRow(row);
            },
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
    if (mounted) {
      setState(() => _onboardingVisible = false);
      await _onboardingStore.markDone();
    }
  }

  void _submit(String raw) {
    final text = raw.trim();
    if (text.length < minQueryLength) {
      _showMessage(AppStrings.queryLessThan3);
      return;
    }
    _queryFocus.unfocus();
    _selectedSurahNo = null;
    _recordRecentSearch(text);
    _searchController.search(text, isVocal: widget.settings.isVocal);
  }

  Future<void> _recordRecentSearch(String query) async {
    final updated = await _recentSearchesStore.add(query);
    if (mounted) {
      setState(() => _recentSearches = updated);
    }
  }

  Future<void> _removeRecentSearch(String query) async {
    final updated = await _recentSearchesStore.remove(query);
    if (mounted) {
      setState(() => _recentSearches = updated);
    }
  }

  Future<void> _clearRecentSearches() async {
    await _recentSearchesStore.clear();
    if (mounted) {
      setState(() => _recentSearches = const []);
    }
  }

  void _searchFor(String query) {
    _queryController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _submit(query);
  }

  void _clearSearch() {
    _selectedSurahNo = null;
    _queryController.clear();
    _searchController.reset();
    _queryFocus.requestFocus();
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startVoiceSearch() async {
    if (!PlatformCapabilities.voiceSearch) {
      return;
    }
    if (_listening) {
      // Tapping again stops the session and keeps whatever was recognized.
      await _speechService?.stop();
      return;
    }
    if (_speechInProgress) {
      return;
    }

    final service = _speechService ??= SpeechService();
    _speechInProgress = true;
    setState(() => _listening = true);
    try {
      final text = await service.listen(
        onPartial: (partial) {
          if (partial.isNotEmpty && mounted) {
            _queryController.value = TextEditingValue(
              text: partial,
              selection: TextSelection.collapsed(offset: partial.length),
            );
          }
        },
      );
      if (!mounted) {
        return;
      }
      if (text == null || text.trim().isEmpty) {
        _showMessage(_speechFailureMessage(service));
        return;
      }
      _searchFor(text.trim());
    } catch (error) {
      debugPrint('Voice search failed: $error');
      if (mounted) {
        _showMessage(AppStrings.speechFailed);
      }
    } finally {
      _speechInProgress = false;
      if (mounted) {
        setState(() => _listening = false);
      }
    }
  }

  String _speechFailureMessage(SpeechService service) {
    debugPrint(
      'Speech search finished without text: '
      'failure=${service.failure} detail=${service.errorDetail}',
    );
    return switch (service.failure) {
      SpeechFailure.permission => AppStrings.speechPermissionDenied,
      SpeechFailure.unavailable =>
        defaultTargetPlatform == TargetPlatform.android
            ? AppStrings.noSpeechAvailable
            : AppStrings.speechUnavailable,
      SpeechFailure.audio => AppStrings.speechFailed,
      SpeechFailure.none ||
      SpeechFailure.noSpeech => AppStrings.speechNotDetected,
    };
  }

  void _openAyat(AyatQuran ayat) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AyatDetailScreen(
          initialAyatId: ayat.id,
          initialAyat: ayat,
          settings: widget.settings,
        ),
      ),
    );
  }

  Future<void> _copyAyat(AyatQuran ayat) async {
    await Clipboard.setData(
      ClipboardData(text: '${ayat.displayArabic}\n${ayat.ayatIndonesian}'),
    );
    _showMessage(AppStrings.copied);
  }

  Future<void> _shareAyat(AyatQuran ayat) async {
    await showShareAyatSheet(context: context, ayat: ayat);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          onShowGuide: () {
            Navigator.of(context).pop();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _maybeShowOnboarding(force: true);
              }
            });
          },
          onOpenHelp: _openHelp,
          onOpenAbout: _openAbout,
          onOpenSourceCode: _openSourceCode,
        ),
      ),
    );
  }

  void _openHelp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HelpScreen(
          onTryExample: (query) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            _searchFor(query);
          },
        ),
      ),
    );
  }

  void _openSourceCode() {
    launchUrl(
      Uri.parse(AppStrings.aboutSourceLink),
      mode: LaunchMode.externalApplication,
    );
  }

  void _openAbout() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
  }

  bool get _isCurrentQueryLatin =>
      !ArabicTextStyle.needsQuranFace(_searchController.query);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasText = _hasText;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final logoCacheHeight = (28 * dpr).round().clamp(28, 281);

    return PopScope(
      canPop: !hasText,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _clearSearch();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 12,
          leading: hasText
              ? IconButton(
                  tooltip: AppStrings.back,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _clearSearch,
                )
              : null,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo_lafzi_small.png',
                height: 28,
                cacheHeight: logoCacheHeight,
                filterQuality: FilterQuality.medium,
                semanticLabel: AppStrings.toolbarLogo,
              ),
              const SizedBox(width: 10),
              Text(AppStrings.appName, style: theme.appBarTheme.titleTextStyle),
            ],
          ),
          actions: [
            IconButton(
              tooltip: AppStrings.bantuan,
              onPressed: _openHelp,
              icon: Icon(Icons.help_outline, color: scheme.onSurfaceVariant),
            ),
            IconButton(
              tooltip: AppStrings.pengaturan,
              onPressed: _openSettings,
              icon: Icon(Icons.tune_rounded, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            if (_status == SearchStatus.success) _buildResultToolbar(context),
            Expanded(child: _buildContent()),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _listening
                  ? ReadingColumn(child: _buildListeningBanner(context))
                  : const SizedBox(width: double.infinity),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 4),
              child: ReadingColumn(child: _buildSearchBar(context, hasText)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultToolbar(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allResults = _searchController.results;
    final visibleCount = _selectedSurahNo == null
        ? allResults.length
        : allResults.where((a) => a.surahNo == _selectedSurahNo).length;

    // Collect distinct surahs only when the result set is broad enough to
    // benefit from narrowing.
    final surahCounts = <int, (String, int)>{};
    if (allResults.length > 12) {
      for (final ayat in allResults) {
        final existing = surahCounts[ayat.surahNo];
        if (existing == null) {
          surahCounts[ayat.surahNo] = (ayat.surahName, 1);
        } else {
          surahCounts[ayat.surahNo] = (existing.$1, existing.$2 + 1);
        }
      }
    }

    return ReadingColumn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.resultCount(visibleCount),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_isCurrentQueryLatin)
                  FilterChip(
                    label: const Text(AppStrings.vokalChip),
                    selected: widget.settings.isVocal,
                    onSelected: widget.settings.setVocal,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text(AppStrings.terjemahanChip),
                  selected: widget.settings.showTranslation,
                  onSelected: widget.settings.setShowTranslation,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ),
          if (surahCounts.length >= 3)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text(AppStrings.semuaSurat),
                      selected: _selectedSurahNo == null,
                      onSelected: (_) =>
                          setState(() => _selectedSurahNo = null),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  for (final entry in surahCounts.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('${entry.value.$1} (${entry.value.$2})'),
                        selected: _selectedSurahNo == entry.key,
                        onSelected: (selected) => setState(
                          () => _selectedSurahNo = selected ? entry.key : null,
                        ),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_status) {
      case SearchStatus.idle:
        return _buildInitialHint();
      case SearchStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case SearchStatus.empty:
      case SearchStatus.error:
        return _buildEmptyResult();
      case SearchStatus.success:
        return _buildResults();
    }
  }

  Widget _buildSearchBar(BuildContext context, bool hasText) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      // A little breathing room above the Android navigation bar.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: KeyedSubtree(
        key: _searchBarKey,
        child: Material(
          elevation: 1,
          shadowColor: scheme.shadow.withValues(alpha: 0.08),
          color: context.lafziColors.searchBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.none,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 16),
                if (!hasText) ...[
                  Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    focusNode: _queryFocus,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submit,
                    maxLines: 1,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 16,
                      fontFamily: _needsQuranFace
                          ? ArabicTextStyle.fontFamily
                          : null,
                    ),
                    decoration: InputDecoration(
                      hintText: AppStrings.searchHint,
                      hintStyle: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 16,
                      ),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  child: hasText
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: _clearSearch,
                              tooltip: AppStrings.clearSearch,
                              icon: Icon(
                                Icons.close,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: IconButton.filled(
                                onPressed: () => _submit(_queryController.text),
                                tooltip: AppStrings.searchAction,
                                icon: const Icon(Icons.search),
                                style: IconButton.styleFrom(
                                  fixedSize: const Size(48, 48),
                                  maximumSize: const Size(48, 48),
                                ),
                              ),
                            ),
                          ],
                        )
                      : PlatformCapabilities.voiceSearch
                      ? Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: IconButton(
                            key: _voiceKey,
                            onPressed: _startVoiceSearch,
                            tooltip: _listening
                                ? AppStrings.stopListening
                                : AppStrings.searchByVoice,
                            icon: Icon(
                              _listening
                                  ? Icons.stop_circle
                                  : Icons.mic_none_rounded,
                              color: _listening
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : const SizedBox(width: 8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListeningBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('listening-banner'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: _startVoiceSearch,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppStrings.listening,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.stop_circle_outlined,
                  size: 20,
                  color: scheme.onPrimaryContainer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInitialHint() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = context.lafziColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: ReadingColumn(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.7,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: extras.goldAccent.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(
                            Icons.menu_book_rounded,
                            size: 28,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppStrings.emptyTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppStrings.emptySubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      if (_recentSearches.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text(
                              AppStrings.pencarianTerakhir,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _clearRecentSearches,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(AppStrings.hapusRiwayat),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final item in _recentSearches)
                              InputChip(
                                label: Text(
                                  item,
                                  style: TextStyle(
                                    fontFamily:
                                        ArabicTextStyle.needsQuranFace(item)
                                        ? ArabicTextStyle.fontFamily
                                        : null,
                                  ),
                                ),
                                onPressed: () => _searchFor(item),
                                onDeleted: () => _removeRecentSearch(item),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          AppStrings.contohPencarian,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      ExampleListCard(
                        child: ExampleList(
                          key: _examplesKey,
                          queries: AppStrings.exampleQueries,
                          onSelected: _searchFor,
                          rotationEnabled: !_onboardingVisible && !_hasText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyResult() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canBroaden = widget.settings.isVocal && _isCurrentQueryLatin;

    return ReadingColumn(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 52,
                color: scheme.outline.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.noResultTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.noResultSubtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (canBroaden) ...[
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: () => widget.settings.setVocal(false),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text(AppStrings.cobaTanpaVokal),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults() {
    final allResults = _searchController.results;
    final results = _selectedSurahNo == null
        ? allResults
        : allResults
              .where((a) => a.surahNo == _selectedSurahNo)
              .toList(growable: false);

    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 20),
      scrollCacheExtent: const ScrollCacheExtent.pixels(600),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final ayat = results[index];
        return ReadingColumn(
          child: AyatCard(
            ayat: ayat,
            position: index + 1,
            showTranslation: widget.settings.showTranslation,
            showSimilarity: widget.settings.showSimilarity,
            arabicFontSize: widget.settings.arabicFontSize,
            onTap: () => _openAyat(ayat),
            onLongPress: () => _copyAyat(ayat),
            onCopy: () => _copyAyat(ayat),
            onShare: () => _shareAyat(ayat),
          ),
        );
      },
    );
  }
}
