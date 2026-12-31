import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Subtle flat skeleton list shown while local SQLite history is loading.
class HistorySkeletonList extends StatelessWidget {
  const HistorySkeletonList({
    super.key,
    this.itemCount = 3,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final muted = context.semanticColors.surfaceMuted;

    return Column(
      children: [
        const Divider(),
        for (var i = 0; i < itemCount; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.md,
              horizontal: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: muted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: i.isEven ? 0.72 : 0.58,
                        child: Container(
                          height: 14,
                          decoration: BoxDecoration(
                            color: muted,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.42,
                        child: Container(
                          height: 11,
                          decoration: BoxDecoration(
                            color: muted,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }
}
