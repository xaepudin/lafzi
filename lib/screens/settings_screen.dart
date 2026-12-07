import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/arabic_text_style.dart';
import '../data/settings_controller.dart';
import '../widgets/reading_column.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    this.onShowGuide,
    this.onOpenHelp,
    this.onOpenAbout,
    this.onOpenSourceCode,
  });

  final SettingsController settings;
  final VoidCallback? onShowGuide;
  final VoidCallback? onOpenHelp;
  final VoidCallback? onOpenAbout;
  final VoidCallback? onOpenSourceCode;

  static const _sampleArabic = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = context.lafziColors;
    final hasInfoSection =
        onShowGuide != null ||
        onOpenHelp != null ||
        onOpenAbout != null ||
        onOpenSourceCode != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(AppStrings.pengaturan),
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: settings,
          builder: (context, _) {
            final selectedPreset = switch (settings.arabicFontSize) {
              <= 23 => 22.0,
              >= 30 => 32.0,
              _ => 26.0,
            };
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: ReadingColumn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Text(
                        AppStrings.bagianPencarian,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Card(
                      elevation: 0,
                      color: extras.cardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            value: settings.isVocal,
                            onChanged: settings.setVocal,
                            title: const Text(AppStrings.isVocalTitle),
                            subtitle: const Text(AppStrings.isVocalSummary),
                          ),
                          const Divider(indent: 16, endIndent: 16),
                          SwitchListTile.adaptive(
                            value: settings.showTranslation,
                            onChanged: settings.setShowTranslation,
                            title: const Text(AppStrings.showTranslationTitle),
                            subtitle: const Text(
                              AppStrings.showTranslationSummary,
                            ),
                          ),
                          const Divider(indent: 16, endIndent: 16),
                          SwitchListTile.adaptive(
                            value: settings.showSimilarity,
                            onChanged: settings.setShowSimilarity,
                            title: const Text(AppStrings.showSimilarityTitle),
                            subtitle: const Text(
                              AppStrings.showSimilaritySummary,
                            ),
                          ),
                          const Divider(indent: 16, endIndent: 16),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  AppStrings.ukuranHurufArab,
                                  style: theme.textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 12),
                                SegmentedButton<double>(
                                  segments: const [
                                    ButtonSegment<double>(
                                      value: 22,
                                      label: Text(AppStrings.ukuranHurufKecil),
                                    ),
                                    ButtonSegment<double>(
                                      value: 26,
                                      label: Text(AppStrings.ukuranHurufSedang),
                                    ),
                                    ButtonSegment<double>(
                                      value: 32,
                                      label: Text(AppStrings.ukuranHurufBesar),
                                    ),
                                  ],
                                  selected: {selectedPreset},
                                  onSelectionChanged: (selection) {
                                    settings.setArabicFontSize(selection.first);
                                  },
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    _sampleArabic,
                                    textAlign: TextAlign.right,
                                    textDirection: TextDirection.rtl,
                                    style: ArabicTextStyle.of(
                                      context,
                                      fontSize: settings.arabicFontSize,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasInfoSection) ...[
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                        child: Text(
                          AppStrings.bagianInformasi,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Card(
                        elevation: 0,
                        color: extras.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        child: Column(
                          children: _buildInfoTiles(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildInfoTiles(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = <Widget>[
      if (onShowGuide != null)
        ListTile(
          leading: Icon(
            Icons.assistant_outlined,
            color: scheme.onSurfaceVariant,
          ),
          title: const Text(AppStrings.panduan),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: scheme.onSurfaceVariant,
          ),
          onTap: onShowGuide,
        ),
      if (onOpenHelp != null)
        ListTile(
          leading: Icon(Icons.help_outline, color: scheme.onSurfaceVariant),
          title: const Text(AppStrings.bantuan),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: scheme.onSurfaceVariant,
          ),
          onTap: onOpenHelp,
        ),
      if (onOpenAbout != null)
        ListTile(
          leading: Icon(Icons.info_outline, color: scheme.onSurfaceVariant),
          title: const Text(AppStrings.about),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: scheme.onSurfaceVariant,
          ),
          onTap: onOpenAbout,
        ),
      if (onOpenSourceCode != null)
        ListTile(
          leading: Icon(Icons.code_rounded, color: scheme.onSurfaceVariant),
          title: const Text(AppStrings.sourceCode),
          trailing: Icon(
            Icons.open_in_new_rounded,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          onTap: onOpenSourceCode,
        ),
    ];

    final result = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        result.add(const Divider(indent: 16, endIndent: 16));
      }
      result.add(items[i]);
    }
    return result;
  }
}
