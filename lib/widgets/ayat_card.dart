import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/ayat_quran.dart';
import 'highlighted_arabic_text.dart';

class AyatCard extends StatelessWidget {
  const AyatCard({
    super.key,
    required this.ayat,
    required this.position,
    required this.showTranslation,
    this.showSimilarity = false,
    this.arabicFontSize = 26,
    this.onTap,
    this.onLongPress,
    this.onCopy,
    this.onShare,
  });

  final AyatQuran ayat;
  final int position;
  final bool showTranslation;

  /// Whether the relevance percentage and bar are shown. Disabled by default;
  /// users can enable it in Settings.
  final bool showSimilarity;
  final double arabicFontSize;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onCopy;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = context.lafziColors;
    final hasActions = onCopy != null || onShare != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        // A flat card with an explicit outline keeps all four edges equally
        // visible; elevation shadows only darken the bottom edge.
        elevation: 0,
        color: extras.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.none,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 16, 18, hasActions ? 10 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 26),
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        '$position',
                        style: TextStyle(
                          color: scheme.onPrimaryContainer,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.suratAyat(
                          ayat.surahName,
                          ayat.surahNo,
                          ayat.ayatNo,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (showSimilarity && ayat.relevance > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${ayat.relevance.round()}%',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (showSimilarity && ayat.relevance > 0) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (ayat.relevance / 100).clamp(0.0, 1.0),
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(2),
                    backgroundColor: scheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
                  ),
                ],
                const SizedBox(height: 16),
                HighlightedArabicText(
                  text: ayat.displayArabic,
                  highlights: ayat.highlightPositions,
                  fontSize: arabicFontSize,
                ),
                if (showTranslation) ...[
                  const SizedBox(height: 12),
                  Text(
                    ayat.ayatIndonesian,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
                if (hasActions) ...[
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (onCopy != null)
                        _CardActionButton(
                          icon: Icons.copy_rounded,
                          label: AppStrings.salin,
                          onPressed: onCopy!,
                        ),
                      if (onShare != null)
                        _CardActionButton(
                          icon: Icons.share_outlined,
                          label: AppStrings.bagikan,
                          onPressed: onShare!,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: const Size(0, 34),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }
}
