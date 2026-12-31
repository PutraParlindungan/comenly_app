import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/summary_result.dart';
import '../providers/summarizer_provider.dart';

/// Shows a concise confirmation dialog and deletes [item] from local history.
/// Returns `true` when the item was deleted so callers (e.g. ResultScreen) can close.
Future<bool> confirmAndDeleteSummary(
  BuildContext context,
  WidgetRef ref,
  SummaryResult item,
) async {
  final title = item.videoMetadata.title.isEmpty
      ? 'rangkuman ini'
      : '"${item.videoMetadata.title}"';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus dari riwayat?'),
      content: Text('Rangkuman untuk $title akan dihapus dari perangkat.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;

  await ref
      .read(recentSummariesProvider.notifier)
      .removeByVideoId(item.videoMetadata.videoId);
  if (!context.mounted) return true;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Riwayat dihapus.')),
    );
  return true;
}
