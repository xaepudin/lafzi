import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/platform_capabilities.dart';
import '../widgets/reading_column.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, this.onTryExample});

  final ValueChanged<String>? onTryExample;

  static const _quickExamples = <String>[
    'allahu samad',
    'munafiqun',
    'yabunayya',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(AppStrings.bantuan),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: ReadingColumn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HelpCard(
                  icon: Icons.sort_rounded,
                  title: AppStrings.helpHeaderOrder,
                  body: AppStrings.helpOrderBody,
                  footer: onTryExample == null
                      ? null
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final query in _quickExamples)
                              ActionChip(
                                label: Text(query),
                                onPressed: () => onTryExample!(query),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                          ],
                        ),
                ),
                if (PlatformCapabilities.voiceSearch) ...[
                  const SizedBox(height: 12),
                  const _HelpCard(
                    icon: Icons.mic_none_rounded,
                    title: AppStrings.helpHeaderVoice,
                    body: AppStrings.helpVoiceBody,
                  ),
                ],
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.tips_and_updates_outlined,
                  title: AppStrings.helpHeaderMismatch,
                  body: AppStrings.helpMismatchBody,
                  footer: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final bullet in AppStrings.helpBullets)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '\u2022 ',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  bullet,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const _HelpCard(
                  icon: Icons.filter_list_rounded,
                  title: AppStrings.helpHeaderTooMany,
                  body: AppStrings.helpTooManyBody,
                ),
                const SizedBox(height: 12),
                const _HelpCard(
                  icon: Icons.share_outlined,
                  title: AppStrings.helpHeaderShare,
                  body: AppStrings.helpShareBody,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({
    required this.icon,
    required this.title,
    required this.body,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = context.lafziColors;

    return Card(
      elevation: 0,
      color: extras.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (footer != null) ...[
              const SizedBox(height: 10),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
