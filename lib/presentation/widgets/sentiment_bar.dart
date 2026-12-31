import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../data/models/summary_result.dart';

/// Restrained horizontal Layer 1 polarity bar (7px) with tabular legend dots.
class SentimentBar extends StatelessWidget {
  const SentimentBar({
    super.key,
    required this.polarity,
  });

  final SentimentPolarity polarity;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: AppSpacing.sentimentBarHeight,
            child: Row(
              children: [
                if (polarity.positif > 0)
                  Expanded(
                    flex: polarity.positif,
                    child: Container(color: semantic.positive),
                  ),
                if (polarity.netral > 0)
                  Expanded(
                    flex: polarity.netral,
                    child: Container(color: semantic.neutral),
                  ),
                if (polarity.negatif > 0)
                  Expanded(
                    flex: polarity.negatif,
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
            _LegendDot(
              color: semantic.positive,
              label: 'Positif ${polarity.positif}%',
            ),
            _LegendDot(
              color: semantic.neutral,
              label: 'Netral ${polarity.netral}%',
            ),
            _LegendDot(
              color: semantic.negative,
              label: 'Negatif ${polarity.negatif}%',
            ),
          ],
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
