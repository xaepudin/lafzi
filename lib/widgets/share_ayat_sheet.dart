import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../models/ayat_quran.dart';
import '../share/share_service.dart';
import 'reading_column.dart';
import 'share_image_card.dart';

/// Opens the unified share bottom sheet (scrollable image preview, theme
/// presets, translation toggle, plus share image / download image / share text).
Future<void> showShareAyatSheet({
  required BuildContext context,
  required AyatQuran ayat,
}) async {
  var selectedStyle = Theme.of(context).brightness == Brightness.dark
      ? ShareCardStyle.night
      : ShareCardStyle.paper;
  var includeTranslation = true;
  final previewScrollController = ScrollController();

  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final theme = Theme.of(sheetContext);
            final scheme = theme.colorScheme;
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: ReadingColumn(
                  maxWidth: 520,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Text(
                        AppStrings.shareSheetTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.shareSheetSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 240),
                        decoration: BoxDecoration(
                          color: selectedStyle.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Scrollbar(
                          controller: previewScrollController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: previewScrollController,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth.isFinite
                                    ? constraints.maxWidth
                                    : 420.0;
                                return ShareImageCard(
                                  ayat: ayat,
                                  width: width,
                                  style: selectedStyle,
                                  showTranslation: includeTranslation,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            AppStrings.temaKartu,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          for (final style in ShareCardStyle.values)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(style.label),
                                selected: selectedStyle == style,
                                onSelected: (_) =>
                                    setSheetState(() => selectedStyle = style),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                        ],
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: includeTranslation,
                        onChanged: (value) =>
                            setSheetState(() => includeTranslation = value),
                        title: const Text(AppStrings.sertakanTerjemahan),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _shareImage(
                            context,
                            ayat,
                            style: selectedStyle,
                            showTranslation: includeTranslation,
                          );
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text(AppStrings.shareImage),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                _downloadImage(
                                  context,
                                  ayat,
                                  style: selectedStyle,
                                  showTranslation: includeTranslation,
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                              ),
                              icon: const Icon(Icons.download_outlined),
                              label: const Text(AppStrings.downloadImage),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                _shareText(context, ayat);
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                              ),
                              icon: const Icon(Icons.text_fields),
                              label: const Text(AppStrings.shareText),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  } finally {
    previewScrollController.dispose();
  }
}

Future<void> _shareText(BuildContext context, AyatQuran ayat) async {
  try {
    await ShareService.instance.shareText(
      suratAyat: AppStrings.suratAyat(ayat.surahName, ayat.surahNo, ayat.ayatNo),
      arabic: ayat.displayArabic,
      translation: ayat.ayatIndonesian,
    );
  } catch (_) {
    if (context.mounted) {
      _showShareError(context);
    }
  }
}

Future<void> _shareImage(
  BuildContext context,
  AyatQuran ayat, {
  required ShareCardStyle style,
  required bool showTranslation,
}) {
  return _runImageAction(
    context: context,
    label: AppStrings.shareImage,
    action: () async {
      await ShareService.instance.shareImage(
        context: context,
        ayat: ayat,
        style: style,
        showTranslation: showTranslation,
      );
      return true;
    },
  );
}

Future<void> _downloadImage(
  BuildContext context,
  AyatQuran ayat, {
  required ShareCardStyle style,
  required bool showTranslation,
}) {
  return _runImageAction(
    context: context,
    label: AppStrings.downloadImage,
    action: () => ShareService.instance.saveImage(
      context: context,
      ayat: ayat,
      style: style,
      showTranslation: showTranslation,
    ),
    successMessage: AppStrings.imageDownloaded,
  );
}

Future<void> _runImageAction({
  required BuildContext context,
  required String label,
  required Future<bool> Function() action,
  String? successMessage,
}) async {
  if (!context.mounted) {
    return;
  }
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: 16),
              Text(label),
            ],
          ),
        ),
      ),
    ),
  );

  var failed = false;
  var succeeded = false;
  try {
    succeeded = await action();
  } catch (_) {
    failed = true;
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
  if (!context.mounted) {
    return;
  }
  if (failed) {
    _showShareError(context);
  } else if (succeeded && successMessage != null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(successMessage)));
  }
}

void _showShareError(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(AppStrings.gagalMembagi),
      content: const Text(AppStrings.tidakBisaMuatGambar),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
