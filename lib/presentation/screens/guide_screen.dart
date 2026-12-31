import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';

/// Phase 1 placeholder outlining the sections for the in-app guide screen.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text('Panduan', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Ringkasan cara menggunakan Comenly dan memahami analisis sentimen.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Card(
          child: Column(
            children: const [
              _GuideRow(
                icon: Icons.key_outlined,
                title: 'Cara membuat API Key gratis',
                subtitle: 'Langkah YouTube Data API v3 dan Gemini/Groq (Fase 6).',
              ),
              Divider(indent: AppSpacing.cardPadding, endIndent: AppSpacing.cardPadding),
              _GuideRow(
                icon: Icons.insights_outlined,
                title: 'Arti Sentimen 2 Lapisan',
                subtitle: 'Polaritas utama + nuansa bercanda, sarkas, kritik, dan tanya.',
              ),
              Divider(indent: AppSpacing.cardPadding, endIndent: AppSpacing.cardPadding),
              _GuideRow(
                icon: Icons.lock_outline_rounded,
                title: 'Privasi & Penyimpanan Lokal',
                subtitle: 'API Key disimpan terenkripsi hanya di perangkatmu.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
