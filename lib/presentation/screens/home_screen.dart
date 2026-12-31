import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../data/models/byok_config.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../widgets/soft_gate_dialog.dart';

/// Home placeholder wired to BYOK connection status and the responsive Soft Gate.
/// Full URL input, paste action, comment limit, and recent history arrive in Phase 5.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final byokAsync = ref.watch(byokConfigProvider);
    final config = byokAsync.value ?? const ByokConfig();

    void openSettings() {
      ref.read(navigationProvider.notifier).select(AppDestination.settings);
    }

    void onSummarizePressed() {
      if (!config.isConfigured) {
        showSoftGate(context, onOpenSettings: openSettings);
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Konfigurasi BYOK siap. Pipeline perangkum akan aktif pada Fase 5.',
            ),
          ),
        );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: openSettings,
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pratinjau Fondasi & Soft Gate',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Form input URL YouTube dan pipeline perangkum akan terhubung pada Fase 5. Kamu bisa menekan tombol di bawah untuk menguji alur Soft Gate.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('home_summarize_button'),
                    onPressed: onSummarizePressed,
                    child: const Text('Rangkum'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: AppSpacing.sentimentBarHeight,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 60,
                          child: Container(color: semantic.positive),
                        ),
                        Expanded(
                          flex: 25,
                          child: Container(color: semantic.neutral),
                        ),
                        Expanded(
                          flex: 15,
                          child: Container(color: semantic.negative),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _LegendDot(color: semantic.positive, label: 'Positif 60%'),
                    _LegendDot(color: semantic.neutral, label: 'Netral 25%'),
                    _LegendDot(color: semantic.negative, label: 'Negatif 15%'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}
