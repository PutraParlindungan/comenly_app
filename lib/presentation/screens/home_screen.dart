import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Phase 1 placeholder showcasing the neutral canvas, borderless surface,
/// Inter typography, and restrained sentiment bar colors.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Rangkum komentar\nYouTube',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Tempel link video untuk lihat inti diskusi dan analisis sentimen 2 lapisan.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pratinjau Fondasi Tema',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Form input URL YouTube dan pipeline perangkum akan terhubung pada Fase 5.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: AppSpacing.sentimentBarHeight,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 60,
                          child: Container(color: semantic.positive),
                        ),
                        Expanded(
                          flex: 25,
                          child: Container(color: semantic.neutral),
                        ),
                        Expanded(
                          flex: 15,
                          child: Container(color: semantic.negative),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _LegendDot(color: semantic.positive, label: 'Positif 60%'),
                    _LegendDot(color: semantic.neutral, label: 'Netral 25%'),
                    _LegendDot(color: semantic.negative, label: 'Negatif 15%'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}
