import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../domain/services/summarizer_orchestrator.dart';

/// Displays real 4-stage summarization progress with an explicit Cancel button.
class LoadingProgressCard extends StatelessWidget {
  const LoadingProgressCard({
    super.key,
    required this.progress,
    required this.onCancel,
  });

  final SummarizationProgress progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final currentIndex = progress.stage.index;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sedang merangkum komentar...',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress.progress.clamp(0.0, 1.0)),
                duration: AppMotion.of(context, AppMotion.medium),
                curve: AppMotion.standard,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: semantic.surfaceMuted,
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final stage in SummarizationStage.values) ...[
              _StageRow(
                label: stage.label,
                state: stage.index < currentIndex
                    ? _StageStatus.done
                    : (stage.index == currentIndex
                        ? _StageStatus.active
                        : _StageStatus.pending),
              ),
              if (stage != SummarizationStage.values.last)
                const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.surfaceMuted,
                borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              ),
              child: Text(
                'Judul video ikut dikirim ke AI agar sarkas & candaan terbaca akurat.',
                style: theme.textTheme.labelMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                key: const Key('cancel_summarize_button'),
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  side: BorderSide(color: semantic.subtleDivider),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppSpacing.controlRadius),
                  ),
                ),
                child: const Text('Batalkan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _StageStatus { done, active, pending }

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.label,
    required this.state,
  });

  final String label;
  final _StageStatus state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semanticColors;

    final Widget icon = switch (state) {
      _StageStatus.done => Icon(
          Icons.check_circle_rounded,
          key: const ValueKey(_StageStatus.done),
          size: 18,
          color: semantic.positive,
        ),
      _StageStatus.active => SizedBox(
          key: const ValueKey(_StageStatus.active),
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.primary,
          ),
        ),
      _StageStatus.pending => Icon(
          Icons.radio_button_unchecked_rounded,
          key: const ValueKey(_StageStatus.pending),
          size: 18,
          color: semantic.subtleDivider,
        ),
    };

    return Row(
      children: [
        SizedBox(
          width: 20,
          child: Center(
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.fast),
              reverseDuration: AppMotion.of(context, AppMotion.exit),
              switchInCurve: AppMotion.decelerate,
              switchOutCurve: AppMotion.accelerate,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: icon,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: state == _StageStatus.pending
                  ? semantic.textSecondary
                  : colorScheme.onSurface,
              fontWeight:
                  state == _StageStatus.active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
