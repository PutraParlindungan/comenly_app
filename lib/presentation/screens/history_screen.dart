import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Phase 1 placeholder for the full summary history view.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text('Riwayat', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Semua rangkuman yang tersimpan lokal akan tampil di sini.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.desktopPadding),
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
                'Pencarian dan filter sentimen akan ditambahkan pada Fase 6.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}
