import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/relative_time_formatter.dart';
import '../../data/models/summary_result.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/summarizer_provider.dart';
import '../widgets/delete_summary_dialog.dart';
import '../widgets/history_skeleton_list.dart';
import 'result_screen.dart';

enum _SentimentFilter {
  all(label: 'Semua', keyName: 'filter_semua'),
  positif(label: 'Positif', keyName: 'filter_positif'),
  netral(label: 'Netral', keyName: 'filter_netral'),
  negatif(label: 'Negatif', keyName: 'filter_negatif');

  const _SentimentFilter({
    required this.label,
    required this.keyName,
  });

  final String label;
  final String keyName;
}

/// Full locally persisted summary history with live search, dominant sentiment
/// filter, instant offline reopening, and per-item deletion.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _SentimentFilter _filter = _SentimentFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SummaryResult> _applyFilters(List<SummaryResult> items) {
    final normalizedQuery = _query.trim().toLowerCase();

    return [
      for (final item in items)
        if (_matchesFilter(item) && _matchesQuery(item, normalizedQuery)) item,
    ];
  }

  bool _matchesFilter(SummaryResult item) {
    if (_filter == _SentimentFilter.all) return true;
    return item.sentiment.dominantLabel == _filter.label;
  }

  bool _matchesQuery(SummaryResult item, String query) {
    if (query.isEmpty) return true;
    final title = item.videoMetadata.title.toLowerCase();
    final channel = item.videoMetadata.channelName.toLowerCase();
    return title.contains(query) || channel.contains(query);
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = _SentimentFilter.all;
    });
  }

  void _openOfflineResult(SummaryResult result) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(initialResult: result),
      ),
    );
  }

  Future<void> _confirmDeleteItem(SummaryResult item) {
    return confirmAndDeleteSummary(context, ref, item);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final historyAsync = ref.watch(recentSummariesProvider);
    final totalCount = historyAsync.value?.length ?? 0;

    return ListView(
      padding: AppSpacing.pagePadding(context),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text('Riwayat', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          totalCount == 0
              ? 'Semua rangkuman tersimpan lokal dan bisa dibuka kapan saja tanpa kuota API.'
              : '$totalCount rangkuman tersimpan lokal · ketuk untuk membuka secara offline.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),

        // Search input
        TextField(
          key: const Key('history_search_field'),
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Cari judul video atau channel...',
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20,
              color: semantic.textSecondary,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Sentiment filter chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in _SentimentFilter.values)
              _SentimentFilterChip(
                key: Key(option.keyName),
                label: option.label,
                selected: _filter == option,
                dotColor: switch (option) {
                  _SentimentFilter.all => null,
                  _SentimentFilter.positif => semantic.positive,
                  _SentimentFilter.netral => semantic.neutral,
                  _SentimentFilter.negatif => semantic.negative,
                },
                onTap: () => setState(() => _filter = option),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.blockGap),

        historyAsync.when(
          loading: () => const HistorySkeletonList(itemCount: 4),
          error: (_, _) => Column(
            children: [
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.desktopPadding,
                ),
                child: Column(
                  children: [
                    Text(
                      'Gagal memuat riwayat lokal.',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: () => ref.invalidate(recentSummariesProvider),
                      child: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ),
          data: (items) {
            if (items.isEmpty) {
              return Column(
                children: [
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.desktopPadding,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 36,
                          color: semantic.textSecondary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Belum ada riwayat rangkuman',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Rangkuman yang kamu buat akan otomatis tersimpan di perangkat ini.',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton(
                          onPressed: () => ref
                              .read(navigationProvider.notifier)
                              .select(AppDestination.home),
                          child: const Text('Mulai di Beranda'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              );
            }

            final filtered = _applyFilters(items);
            if (filtered.isEmpty) {
              return Column(
                children: [
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.desktopPadding,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 32,
                          color: semantic.textSecondary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Tidak ada rangkuman yang cocok',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Coba kata kunci lain atau ubah filter sentimen.',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: _resetFilters,
                          child: const Text('Reset Filter'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              );
            }

            return Column(
              children: [
                const Divider(),
                for (final item in filtered) ...[
                  _HistoryItemRow(
                    result: item,
                    onTap: () => _openOfflineResult(item),
                    onDelete: () => _confirmDeleteItem(item),
                  ),
                  const Divider(),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SentimentFilterChip extends StatelessWidget {
  const _SentimentFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool selected;
  final Color? dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final selectedBg = colorScheme.primary.withValues(
      alpha: theme.brightness == Brightness.light ? 0.10 : 0.18,
    );

    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.fast),
      curve: AppMotion.standard,
      decoration: BoxDecoration(
        color: selected ? selectedBg : semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected ? colorScheme.primary : colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryItemRow extends StatelessWidget {
  const _HistoryItemRow({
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

    final channel = result.videoMetadata.channelName;
    final timeAgo = RelativeTimeFormatter.format(result.createdAt);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (channel.isNotEmpty) channel,
                      '${result.analyzedCommentCount} komen',
                      '$dominant $dominantPercent%',
                      timeAgo,
                    ].join(' · '),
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
              key: Key('delete_history_${result.videoMetadata.videoId}'),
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
