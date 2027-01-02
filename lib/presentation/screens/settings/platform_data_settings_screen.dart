import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../providers/summarizer_provider.dart';
import 'settings_shared_widgets.dart';

/// Settings sub-page for active comment source platforms and local data actions.
class PlatformDataSettingsScreen extends ConsumerWidget {
  const PlatformDataSettingsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  Future<void> _confirmClearHistory(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua riwayat lokal?'),
        content: const Text(
          'Tindakan ini akan menghapus seluruh riwayat rangkuman yang tersimpan di perangkat.',
        ),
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

    if (confirmed != true || !context.mounted) return;
    await ref.read(recentSummariesProvider.notifier).clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Semua riwayat lokal telah dihapus.')),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semantic = context.semanticColors;

    return SettingsSubPageScaffold(
      title: 'Platform & Data',
      onBack: onBack,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const ListTile(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.cardPadding,
                  vertical: AppSpacing.xs,
                ),
                leading: Icon(Icons.ondemand_video_outlined),
                title: Text('Platform aktif: YouTube'),
                subtitle: Text(
                  'Arsitektur adapter siap ekspansi ke platform lain.',
                ),
              ),
              const Divider(
                indent: AppSpacing.cardPadding,
                endIndent: AppSpacing.cardPadding,
              ),
              ListTile(
                key: const Key('clear_history_tile'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.cardPadding,
                  vertical: AppSpacing.xs,
                ),
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: semantic.negative,
                ),
                title: Text(
                  'Hapus semua riwayat lokal',
                  style: TextStyle(color: semantic.negative),
                ),
                subtitle: const Text(
                  'Bersihkan seluruh rangkuman yang tersimpan di perangkat.',
                ),
                onTap: () => _confirmClearHistory(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
