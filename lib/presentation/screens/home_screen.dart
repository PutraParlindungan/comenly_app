import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/relative_time_formatter.dart';
import '../../data/models/byok_config.dart';
import '../../data/models/summary_result.dart';
import '../../domain/services/summarizer_orchestrator.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../providers/summarizer_provider.dart';
import '../widgets/calm_error_card.dart';
import '../widgets/delete_summary_dialog.dart';
import '../widgets/history_skeleton_list.dart';
import '../widgets/loading_progress_card.dart';
import '../widgets/soft_gate_dialog.dart';
import 'result_screen.dart';

/// Main dashboard screen for pasting YouTube URLs, selecting comment limits,
/// running 4-stage summarization with cancel support, and viewing recent items
/// in a responsive full-width single-column layout.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  int _commentLimit = 200;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _openSettings() {
    ref.read(navigationProvider.notifier).select(AppDestination.settings);
  }

  void _openHistory() {
    ref.read(navigationProvider.notifier).select(AppDestination.history);
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;

    if (text.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Clipboard masih kosong.')),
        );
      return;
    }

    _urlController.text = text;
    _urlController.selection = TextSelection.collapsed(offset: text.length);
    ref.read(summarizerProvider.notifier).clearError();
  }

  Future<void> _startSummarize({String? overrideUrl, int? overrideLimit}) async {
    final config = await ref.read(byokConfigProvider.future);
    if (!mounted) return;
    if (!config.isConfigured) {
      await showSoftGate(context, onOpenSettings: _openSettings);
      return;
    }

    final url = (overrideUrl ?? _urlController.text).trim();
    final limit = overrideLimit ?? _commentLimit;

    final result = await ref.read(summarizerProvider.notifier).summarize(
          url: url,
          commentLimit: limit,
        );

    if (result != null && mounted) {
      _openResult(result);
    }
  }

  void _openResult(SummaryResult result) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(initialResult: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final byokAsync = ref.watch(byokConfigProvider);
    final config = byokAsync.value ?? const ByokConfig();
    final summaryState = ref.watch(summarizerProvider);
    final recentSummariesAsync = ref.watch(recentSummariesProvider);
    final totalHistoryCount = recentSummariesAsync.value?.length ?? 0;

    final statusPill = InkWell(
      onTap: _openSettings,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: semantic.subtleDivider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: byokAsync.isLoading
                    ? semantic.neutral
                    : (config.isConfigured
                        ? semantic.positive
                        : semantic.warning),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                byokAsync.isLoading
                    ? 'Memeriksa key...'
                    : (config.isConfigured
                        ? 'BYOK aktif (${config.aiProvider.label})'
                        : 'Belum ada key · Atur di Setelan'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );

    final promptArea = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.medium),
          reverseDuration: AppMotion.of(context, AppMotion.exit),
          switchInCurve: AppMotion.decelerate,
          switchOutCurve: AppMotion.accelerate,
          layoutBuilder: AppMotion.topAlignedLayoutBuilder,
          transitionBuilder: AppMotion.fadeSlideTransition,
          child: summaryState.isLoading
              ? LoadingProgressCard(
                  key: const ValueKey('home_loading_card'),
                  progress: summaryState.progress ??
                      SummarizationProgress.fromStage(
                        SummarizationStage.fetchingMetadata,
                      ),
                  onCancel: () =>
                      ref.read(summarizerProvider.notifier).cancel(),
                )
              : Card(
                  key: const ValueKey('home_input_card'),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, fieldConstraints) {
                            final isNarrowField =
                                fieldConstraints.maxWidth < 380;
                            return TextField(
                              key: const Key('youtube_url_field'),
                              controller: _urlController,
                              keyboardType: TextInputType.url,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _startSummarize(),
                              onChanged: (_) => ref
                                  .read(summarizerProvider.notifier)
                                  .clearError(),
                              decoration: InputDecoration(
                                hintText: isNarrowField
                                    ? 'Link YouTube...'
                                    : 'Paste link YouTube...',
                                suffixIcon:
                                    ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: _urlController,
                                  builder: (context, value, _) {
                                    return Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (value.text.isNotEmpty)
                                          IconButton(
                                            tooltip: 'Hapus link',
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                            ),
                                            onPressed: () {
                                              _urlController.clear();
                                              ref
                                                  .read(
                                                    summarizerProvider.notifier,
                                                  )
                                                  .clearError();
                                            },
                                          ),
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(right: 6),
                                          child: TextButton.icon(
                                            key: const Key('paste_url_button'),
                                            onPressed: _pasteFromClipboard,
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 6,
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.content_paste_rounded,
                                              size: 15,
                                            ),
                                            label: const Text('Paste'),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Divider(),
                        const SizedBox(height: AppSpacing.md),
                        LayoutBuilder(
                          builder: (context, promptConstraints) {
                            final limitSelector = _CommentLimitPillSelector(
                              key: const Key('comment_limit_selector'),
                              selectedLimit: _commentLimit,
                              onChanged: (value) {
                                setState(() => _commentLimit = value);
                              },
                            );

                            final summarizeButton = FilledButton.icon(
                              key: const Key('home_summarize_button'),
                              onPressed: _startSummarize,
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 17,
                              ),
                              label: const Text('Rangkum'),
                            );

                            // Model 2: 1 crisp row with pill selector expanding next to Rangkum.
                            if (promptConstraints.maxWidth >= 420) {
                              return Row(
                                children: [
                                  Expanded(child: limitSelector),
                                  const SizedBox(width: AppSpacing.md),
                                  summarizeButton,
                                ],
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Batas komentar teratas',
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                limitSelector,
                                const SizedBox(height: AppSpacing.md),
                                SizedBox(
                                  width: double.infinity,
                                  child: summarizeButton,
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: AppMotion.of(context, AppMotion.medium),
            reverseDuration: AppMotion.of(context, AppMotion.exit),
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.medium),
              reverseDuration: AppMotion.of(context, AppMotion.exit),
              switchInCurve: AppMotion.decelerate,
              switchOutCurve: AppMotion.accelerate,
              layoutBuilder: AppMotion.topAlignedLayoutBuilder,
              transitionBuilder: AppMotion.fadeSlideTransition,
              child: !summaryState.isLoading && summaryState.error != null
                  ? Padding(
                      key: ValueKey(summaryState.error.runtimeType),
                      padding: const EdgeInsets.only(top: AppSpacing.lg),
                      child: CalmErrorCard(
                        error: summaryState.error!,
                        onOpenSettings: _openSettings,
                        onRetry: () => _startSummarize(
                          overrideUrl: summaryState.lastUrl,
                          overrideLimit: summaryState.lastLimit,
                        ),
                        onDismiss: () =>
                            ref.read(summarizerProvider.notifier).clearError(),
                      ),
                    )
                  : const SizedBox(
                      key: ValueKey('no_home_error'),
                      width: double.infinity,
                      height: 0,
                    ),
            ),
          ),
        ),
      ],
    );

    final quickInfoSection = LayoutBuilder(
      builder: (context, infoConstraints) {
        final modelCard = _QuickInfoCard(
          label: 'Model AI Aktif',
          value: config.isConfigured
              ? config.effectiveAiModel
              : 'Belum diatur',
          onTap: _openSettings,
        );
        final historyCountCard = _QuickInfoCard(
          label: 'Total Riwayat Lokal',
          value: totalHistoryCount == 0
              ? 'Belum ada data'
              : '$totalHistoryCount Video',
          onTap: _openHistory,
        );

        if (infoConstraints.maxWidth >= 520) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: modelCard),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: historyCountCard),
              ],
            ),
          );
        }

        return Column(
          children: [
            SizedBox(width: double.infinity, child: modelCard),
            const SizedBox(height: AppSpacing.md),
            SizedBox(width: double.infinity, child: historyCountCard),
          ],
        );
      },
    );

    final historyCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Riwayat terakhir',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: _openHistory,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Semua'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            recentSummariesAsync.when(
              loading: () => const HistorySkeletonList(itemCount: 3),
              error: (_, _) => const SizedBox.shrink(),
              data: (allItems) {
                final recentPreview = allItems.take(5).toList();
                if (recentPreview.isEmpty) {
                  return Column(
                    children: [
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sectionGap,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.forum_outlined,
                              size: 28,
                              color: semantic.textSecondary,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Belum ada riwayat rangkuman',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Tempel link YouTube di atas untuk mulai merangkum.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < recentPreview.length; i++) ...[
                      if (i > 0) const Divider(),
                      _RecentSummaryTile(
                        result: recentPreview[i],
                        onTap: () => _openResult(recentPreview[i]),
                        onDelete: () => confirmAndDeleteSummary(
                          context,
                          ref,
                          recentPreview[i],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideHeader = constraints.maxWidth >= 680;

        return ListView(
          padding: AppSpacing.pagePadding(context),
          children: [
            const SizedBox(height: AppSpacing.sm),
            if (isWideHeader)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rangkum komentar YouTube',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Tempel link video untuk lihat inti diskusi dan analisis sentimen 2 lapisan.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  statusPill,
                ],
              )
            else ...[
              Align(
                alignment: Alignment.centerLeft,
                child: statusPill,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Rangkum komentar YouTube',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tempel link video untuk lihat inti diskusi dan analisis sentimen 2 lapisan.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: AppSpacing.sectionGap),
            promptArea,
            const SizedBox(height: AppSpacing.blockGap),
            quickInfoSection,
            const SizedBox(height: AppSpacing.sectionGap),
            historyCard,
          ],
        );
      },
    );
  }
}

/// Soft pill-track selector where the active comment limit expands to show
/// e.g. "200 komen" inside an elevated crisp surface pill.
class _CommentLimitPillSelector extends StatelessWidget {
  const _CommentLimitPillSelector({
    super.key,
    required this.selectedLimit,
    required this.onChanged,
  });

  final int selectedLimit;
  final ValueChanged<int> onChanged;

  static const _limits = [100, 200, 300];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final limit in _limits)
            Expanded(
              flex: limit == selectedLimit ? 3 : 2,
              child: _PillOption(
                label: limit == selectedLimit ? '$limit komen' : '$limit',
                isSelected: limit == selectedLimit,
                onTap: () => onChanged(limit),
                surfaceColor: theme.colorScheme.surface,
                borderColor: semantic.subtleDivider,
                activeTextColor: theme.colorScheme.onSurface,
                inactiveTextColor: semantic.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _PillOption extends StatelessWidget {
  const _PillOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.surfaceColor,
    required this.borderColor,
    required this.activeTextColor,
    required this.inactiveTextColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color surfaceColor;
  final Color borderColor;
  final Color activeTextColor;
  final Color inactiveTextColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? surfaceColor : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected ? borderColor : Colors.transparent,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? activeTextColor : inactiveTextColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickInfoCard extends StatelessWidget {
  const _QuickInfoCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelMedium),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentSummaryTile extends StatelessWidget {
  const _RecentSummaryTile({
    required this.result,
    required this.onTap,
    required this.onDelete,
  });

  final SummaryResult result;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final sentiment = result.sentiment;
    final dominant = sentiment.dominantLabel;

    final dotColor = semantic.colorForPolarity(dominant);

    final dominantPercent = switch (dominant) {
      'Positif' => sentiment.positif,
      'Negatif' => sentiment.negatif,
      _ => sentiment.netral,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.videoMetadata.title.isEmpty
                        ? 'Video YouTube'
                        : result.videoMetadata.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${result.analyzedCommentCount} komen · $dominant $dominantPercent% · ${RelativeTimeFormatter.format(result.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: Key('home_delete_history_${result.videoMetadata.videoId}'),
              tooltip: 'Hapus riwayat',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: semantic.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
