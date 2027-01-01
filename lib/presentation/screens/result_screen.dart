import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/summary_copy_formatter.dart';
import '../../data/models/summary_result.dart';
import '../../domain/services/summarizer_orchestrator.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../providers/summarizer_provider.dart';
import '../widgets/calm_error_card.dart';
import '../widgets/delete_summary_dialog.dart';
import '../widgets/loading_progress_card.dart';
import '../widgets/sentiment_bar.dart';

enum ResultDetailTab {
  proKontra(label: 'Pro & Kontra'),
  topik(label: 'Topik'),
  highlight(label: 'Highlight');

  const ResultDetailTab({required this.label});

  final String label;
}

/// Progressive-disclosure summary result screen showing video header, TL;DR & Vibe,
/// 2-layer sentiment analysis, and tabbed details (Pro & Kontra, Topik, Highlight).
class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({
    super.key,
    required this.initialResult,
  });

  final SummaryResult initialResult;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  late SummaryResult _result;
  ResultDetailTab _selectedTab = ResultDetailTab.proKontra;

  // Isolated refresh state so HomeScreen errors/loading never leak into ResultScreen.
  bool _isRefreshing = false;
  SummarizationProgress? _refreshProgress;
  AppException? _refreshError;
  CancelToken? _refreshCancelToken;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
  }

  @override
  void dispose() {
    _refreshCancelToken?.cancel('Result screen closed');
    _refreshCancelToken = null;
    super.dispose();
  }

  Future<void> _copySummary() async {
    final text = SummaryCopyFormatter.format(_result);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Ringkasan disalin ke clipboard.')),
      );
  }

  void _cancelRefresh() {
    final token = _refreshCancelToken;
    _refreshCancelToken = null;
    token?.cancel('Cancelled by user');
    if (mounted) {
      setState(() {
        _isRefreshing = false;
        _refreshProgress = null;
      });
    }
  }

  Future<void> _refreshSummary() async {
    final sourceUrl = _result.videoMetadata.effectiveSourceUrl;
    if (sourceUrl.isEmpty || _isRefreshing) return;

    final config = await ref.read(byokConfigProvider.future);
    if (!mounted) return;
    if (!config.isConfigured) {
      setState(() {
        _refreshError = const ApiKeyRejectedException(
          'API Key belum lengkap. Atur YouTube & AI Key di Setelan.',
        );
      });
      return;
    }

    final lastLimit = ref.read(summarizerProvider).lastLimit;
    _refreshCancelToken?.cancel('Replaced by new refresh');
    final cancelToken = CancelToken();
    _refreshCancelToken = cancelToken;

    setState(() {
      _isRefreshing = true;
      _refreshError = null;
      _refreshProgress = SummarizationProgress.fromStage(
        SummarizationStage.fetchingMetadata,
      );
    });

    try {
      final orchestrator =
          ref.read(summarizerOrchestratorFactoryProvider)(config);
      final refreshed = await orchestrator.summarize(
        url: sourceUrl,
        commentLimit: lastLimit,
        cancelToken: cancelToken,
        onProgress: (progress) {
          if (mounted && _refreshCancelToken == cancelToken) {
            setState(() => _refreshProgress = progress);
          }
        },
      );

      if (!mounted || _refreshCancelToken != cancelToken) return;

      await ref.read(recentSummariesProvider.notifier).addOrReplace(refreshed);
      if (!mounted || _refreshCancelToken != cancelToken) return;

      _refreshCancelToken = null;
      setState(() {
        _result = refreshed;
        _isRefreshing = false;
        _refreshProgress = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Rangkuman diperbarui.')),
        );
    } on RequestCancelledException {
      if (mounted && _refreshCancelToken == cancelToken) {
        _refreshCancelToken = null;
        setState(() {
          _isRefreshing = false;
          _refreshProgress = null;
        });
      }
    } on AppException catch (error) {
      if (mounted && _refreshCancelToken == cancelToken) {
        _refreshCancelToken = null;
        setState(() {
          _isRefreshing = false;
          _refreshProgress = null;
          _refreshError = error;
        });
      }
    } catch (_) {
      if (mounted && _refreshCancelToken == cancelToken) {
        _refreshCancelToken = null;
        setState(() {
          _isRefreshing = false;
          _refreshProgress = null;
          _refreshError = const UnexpectedApiException();
        });
      }
    }
  }

  Future<void> _deleteSummary() async {
    final deleted = await confirmAndDeleteSummary(context, ref, _result);
    if (deleted && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openSettingsAndPop() {
    ref.read(navigationProvider.notifier).select(AppDestination.settings);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final meta = _result.videoMetadata;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < AppBreakpoints.mobileMaxWidth;
    final useCompactTabLabels = screenWidth < 380;
    final horizontalPadding = isCompact
        ? AppSpacing.lg
        : (screenWidth <= AppBreakpoints.tabletMaxWidth
            ? AppSpacing.sectionGap
            : AppSpacing.desktopPadding);

    final tldrBlock = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 15,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'RINGKASAN & VIBE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(_result.tldr, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Suasana komentar: ${_result.vibe}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );

    final sentimentCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SENTIMEN UTAMA (100%)',
              style: theme.textTheme.labelMedium?.copyWith(
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SentimentBar(polarity: _result.sentiment),
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'NUANSA KOMENTAR',
              style: theme.textTheme.labelMedium?.copyWith(
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _NuanceChip(
                  icon: Icons.sentiment_satisfied_outlined,
                  label: 'Bercanda',
                  percent: _result.nuance.bercanda,
                ),
                _NuanceChip(
                  icon: Icons.lightbulb_outline_rounded,
                  label: 'Kritik & Saran',
                  percent: _result.nuance.kritikSaran,
                ),
                _NuanceChip(
                  icon: Icons.help_outline_rounded,
                  label: 'Tanya/Info',
                  percent: _result.nuance.tanyaInfo,
                ),
                _NuanceChip(
                  icon: Icons.bolt_rounded,
                  label: 'Sarkas',
                  percent: _result.nuance.sarkas,
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final detailTabsBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ResultDetailTab>(
            key: const Key('result_detail_tabs'),
            segments: [
              for (final tab in ResultDetailTab.values)
                ButtonSegment<ResultDetailTab>(
                  value: tab,
                  label: Text(
                    useCompactTabLabels && tab == ResultDetailTab.proKontra
                        ? 'Pro/Kontra'
                        : tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            selected: {_selectedTab},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              setState(() => _selectedTab = selection.first);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.fast),
          reverseDuration: AppMotion.of(context, AppMotion.exit),
          switchInCurve: AppMotion.decelerate,
          switchOutCurve: AppMotion.accelerate,
          layoutBuilder: AppMotion.topAlignedLayoutBuilder,
          transitionBuilder: AppMotion.fadeSlideTransition,
          child: KeyedSubtree(
            key: ValueKey(_selectedTab),
            child: switch (_selectedTab) {
              ResultDetailTab.proKontra => _ProKontraSection(
                  pro: _result.pro,
                  kontra: _result.kontra,
                ),
              ResultDetailTab.topik => _TopicsSection(
                  topics: _result.topik,
                ),
              ResultDetailTab.highlight => _HighlightsSection(
                  highlights: _result.highlight,
                ),
            },
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Rangkuman'),
        actions: [
          if (isCompact)
            IconButton(
              key: const Key('copy_summary_button'),
              tooltip: 'Salin ringkasan',
              onPressed: _copySummary,
              icon: const Icon(Icons.copy_rounded, size: 20),
            )
          else
            TextButton.icon(
              key: const Key('copy_summary_button'),
              onPressed: _copySummary,
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Salin'),
            ),
          IconButton(
            key: const Key('refresh_summary_button'),
            tooltip: 'Rangkum ulang video',
            onPressed: _isRefreshing ? null : _refreshSummary,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            key: const Key('delete_summary_button'),
            tooltip: 'Hapus rangkuman',
            onPressed: _isRefreshing ? null : _deleteSummary,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: _isRefreshing ? null : semantic.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSpacing.sm,
            horizontalPadding,
            AppSpacing.desktopPadding,
          ),
          children: [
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
                  child: _isRefreshing
                      ? Padding(
                          key: const ValueKey('result_refresh_loading'),
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.sectionGap,
                          ),
                          child: LoadingProgressCard(
                            progress: _refreshProgress ??
                                SummarizationProgress.fromStage(
                                  SummarizationStage.fetchingMetadata,
                                ),
                            onCancel: _cancelRefresh,
                          ),
                        )
                      : (_refreshError != null
                          ? Padding(
                              key: ValueKey(_refreshError.runtimeType),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sectionGap,
                              ),
                              child: CalmErrorCard(
                                error: _refreshError!,
                                onOpenSettings: _openSettingsAndPop,
                                onRetry: _refreshSummary,
                                onDismiss: () =>
                                    setState(() => _refreshError = null),
                              ),
                            )
                          : const SizedBox(
                              key: ValueKey('result_no_banner'),
                              width: double.infinity,
                              height: 0,
                            )),
                ),
              ),
            ),

            // 1. Video Header
            _VideoHeader(
              thumbnailUrl: meta.thumbnailUrl,
              title: meta.title,
              channelName: meta.channelName,
              analyzedCount: _result.analyzedCommentCount,
              filteredSpamCount: _result.filteredSpamCount,
              providerLabel:
                  '${_result.provider.label} · ${_result.modelName}',
            ),
            const SizedBox(height: AppSpacing.sectionGap),

            // 2. TL;DR & Vibe
            tldrBlock,
            const SizedBox(height: AppSpacing.sectionGap),

            // 3. Two-Layer Sentiment & Nuance
            sentimentCard,
            const SizedBox(height: AppSpacing.sectionGap),

            // 4. Progressive Disclosure Detail Tabs (Pro & Kontra stays 2-column on wide screens)
            detailTabsBlock,
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Analisis berdasarkan ${_result.analyzedCommentCount} komentar teratas.',
              style: theme.textTheme.labelMedium?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoHeader extends StatelessWidget {
  const _VideoHeader({
    required this.thumbnailUrl,
    required this.title,
    required this.channelName,
    required this.analyzedCount,
    required this.filteredSpamCount,
    required this.providerLabel,
  });

  final String thumbnailUrl;
  final String title;
  final String channelName;
  final int analyzedCount;
  final int filteredSpamCount;
  final String providerLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
          child: Container(
            width: 112,
            height: 63,
            color: semantic.surfaceMuted,
            child: thumbnailUrl.isEmpty
                ? Icon(
                    Icons.ondemand_video_outlined,
                    color: semantic.textSecondary,
                  )
                : Image.network(
                    thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.ondemand_video_outlined,
                      color: semantic.textSecondary,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.isEmpty ? 'Video YouTube' : title,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                [
                  if (channelName.isNotEmpty) channelName,
                  '$analyzedCount komentar dianalisis',
                  '$filteredSpamCount spam difilter',
                ].join(' · '),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                providerLabel,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NuanceChip extends StatelessWidget {
  const _NuanceChip({
    required this.icon,
    required this.label,
    required this.percent,
  });

  final IconData icon;
  final String label;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: semantic.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label $percent%',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProKontraSection extends StatelessWidget {
  const _ProKontraSection({
    required this.pro,
    required this.kontra,
  });

  final List<String> pro;
  final List<String> kontra;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    final proCard = _PointListCard(
      title: 'Yang disukai (Pro)',
      emptyText: 'Tidak ada poin pujian khusus yang menonjol.',
      items: pro,
      icon: Icons.thumb_up_outlined,
      dotColor: semantic.positive,
    );
    final kontraCard = _PointListCard(
      title: 'Yang dikritik (Kontra)',
      emptyText: 'Tidak ada kritik menonjol dari penonton.',
      items: kontra,
      icon: Icons.thumb_down_outlined,
      dotColor: semantic.negative,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 500) {
          return Row(
            key: const Key('pro_kontra_two_column'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: proCard),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: kontraCard),
            ],
          );
        }

        return Column(
          key: const Key('pro_kontra_stacked'),
          children: [
            proCard,
            const SizedBox(height: AppSpacing.lg),
            kontraCard,
          ],
        );
      },
    );
  }
}

class _PointListCard extends StatelessWidget {
  const _PointListCard({
    required this.title,
    required this.emptyText,
    required this.items,
    required this.icon,
    required this.dotColor,
  });

  final String title;
  final String emptyText;
  final List<String> items;
  final IconData icon;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: dotColor),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              Text(emptyText, style: theme.textTheme.bodyMedium)
            else
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        items[i],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _TopicsSection extends StatelessWidget {
  const _TopicsSection({required this.topics});

  final List<TopicItem> topics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: topics.isEmpty
            ? Text(
                'Belum ada topik dominan yang teridentifikasi.',
                style: theme.textTheme.bodyMedium,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < topics.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            topics[i].nama,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          '${topics[i].persen}%',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0.0,
                          end: (topics[i].persen / 100).clamp(0.0, 1.0),
                        ),
                        duration: AppMotion.of(context, AppMotion.emphasis),
                        curve: AppMotion.decelerate,
                        builder: (context, value, _) {
                          return LinearProgressIndicator(
                            value: value,
                            minHeight: 5,
                            backgroundColor: semantic.surfaceMuted,
                            color: theme.colorScheme.primary,
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _HighlightsSection extends StatelessWidget {
  const _HighlightsSection({required this.highlights});

  final List<HighlightComment> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    if (highlights.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Text(
            'Belum ada kutipan highlight yang dipilih.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < highlights.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          _HighlightCard(
            item: highlights[i],
            accentColor: semantic.colorForPolarity(highlights[i].polaritas),
          ),
        ],
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.item,
    required this.accentColor,
  });

  final HighlightComment item;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final metaParts = [
      item.polaritas,
      if (item.nuansa.isNotEmpty) item.nuansa,
      '${item.likes} likes',
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '"${item.teks}"',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      metaParts.join(' · '),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
