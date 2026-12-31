import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../data/models/byok_config.dart';
import '../../data/models/summary_result.dart';
import '../../domain/services/summarizer_orchestrator.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../providers/summarizer_provider.dart';
import '../widgets/calm_error_card.dart';
import '../widgets/loading_progress_card.dart';
import '../widgets/soft_gate_dialog.dart';
import 'result_screen.dart';

/// Main dashboard screen for pasting YouTube URLs, selecting comment limits,
/// running 4-stage summarization with cancel support, and viewing recent items.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  int _commentLimit = 200;

  @override
  void initState() {
    super.initState();
    _urlController.addListener(_onUrlChanged);
  }

  @override
  void dispose() {
    _urlController.removeListener(_onUrlChanged);
    _urlController.dispose();
    super.dispose();
  }

  void _onUrlChanged() {
    if (mounted) setState(() {});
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
    final config = ref.read(byokConfigProvider).value ?? const ByokConfig();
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
    final recentSummaries = ref.watch(recentSummariesProvider);

    final recentPreview = recentSummaries.take(5).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: _openSettings,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: semantic.surfaceMuted,
                borderRadius: BorderRadius.circular(20),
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
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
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

        if (summaryState.isLoading)
          LoadingProgressCard(
            progress: summaryState.progress ??
                SummarizationProgress.fromStage(
                  SummarizationStage.fetchingMetadata,
                ),
            onCancel: () => ref.read(summarizerProvider.notifier).cancel(),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const Key('youtube_url_field'),
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _startSummarize(),
                    onChanged: (_) =>
                        ref.read(summarizerProvider.notifier).clearError(),
                    decoration: InputDecoration(
                      hintText: 'Paste link YouTube...',
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_urlController.text.isNotEmpty)
                            IconButton(
                              tooltip: 'Hapus link',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _urlController.clear();
                                ref
                                    .read(summarizerProvider.notifier)
                                    .clearError();
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: TextButton(
                              key: const Key('paste_url_button'),
                              onPressed: _pasteFromClipboard,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              child: const Text('Paste'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Batas komentar teratas',
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      key: const Key('comment_limit_selector'),
                      segments: const [
                        ButtonSegment<int>(value: 100, label: Text('100')),
                        ButtonSegment<int>(value: 200, label: Text('200')),
                        ButtonSegment<int>(value: 300, label: Text('300')),
                      ],
                      selected: {_commentLimit},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        setState(() => _commentLimit = selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('home_summarize_button'),
                      onPressed: _startSummarize,
                      child: const Text('Rangkum'),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (!summaryState.isLoading && summaryState.error != null) ...[
          const SizedBox(height: AppSpacing.lg),
          CalmErrorCard(
            error: summaryState.error!,
            onOpenSettings: _openSettings,
            onRetry: () => _startSummarize(
              overrideUrl: summaryState.lastUrl,
              overrideLimit: summaryState.lastLimit,
            ),
            onDismiss: () => ref.read(summarizerProvider.notifier).clearError(),
          ),
        ],

        const SizedBox(height: AppSpacing.sectionGap),
        Row(
          children: [
            Text('Riwayat terakhir', style: theme.textTheme.titleMedium),
            const Spacer(),
            TextButton(
              onPressed: _openHistory,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Semua'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (recentPreview.isEmpty)
          Column(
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
                      'Belum ada rangkuman di sesi ini',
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
              const Divider(),
            ],
          )
        else
          Column(
            children: [
              const Divider(),
              for (final item in recentPreview) ...[
                _RecentSummaryTile(
                  result: item,
                  onTap: () => _openResult(item),
                ),
                const Divider(),
              ],
            ],
          ),
      ],
    );
  }
}

class _RecentSummaryTile extends StatelessWidget {
  const _RecentSummaryTile({
    required this.result,
    required this.onTap,
  });

  final SummaryResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final sentiment = result.sentiment;
    final dominant = sentiment.dominantLabel;

    final dotColor = switch (dominant) {
      'Positif' => semantic.positive,
      'Negatif' => semantic.negative,
      _ => semantic.neutral,
    };

    final dominantPercent = switch (dominant) {
      'Positif' => sentiment.positif,
      'Negatif' => sentiment.negatif,
      _ => sentiment.netral,
    };

    return InkWell(
      onTap: onTap,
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
                    '${result.analyzedCommentCount} komen · $dominant $dominantPercent% · ${result.provider.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: semantic.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
