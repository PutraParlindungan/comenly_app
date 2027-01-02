import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../data/local/preferences_service.dart';
import '../../providers/app_settings_providers.dart';
import 'settings_shared_widgets.dart';

/// Settings sub-page for theme mode (System / Light / Dark) and text scale.
class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final themeMode = ref.watch(themeModeProvider);
    final textScale = ref.watch(textScaleProvider);
    final textScaleNotifier = ref.read(textScaleProvider.notifier);

    return SettingsSubPageScaffold(
      title: 'Tampilan',
      onBack: onBack,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tema Aplikasi',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Pilihan tema dan ukuran teks tersimpan otomatis di perangkat ini.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {themeMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(selection.first);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Divider(),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ukuran Teks',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.surfaceMuted,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${(textScale * 100).round()}%',
                        key: const Key('text_scale_percent_label'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if ((textScale - PreferencesService.defaultTextScale)
                            .abs() >
                        0.001) ...[
                      const SizedBox(width: AppSpacing.xs),
                      TextButton(
                        key: const Key('text_scale_reset_button'),
                        onPressed: textScaleNotifier.reset,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                        child: const Text('Reset'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _TextScaleStepButton(
                      key: const Key('text_scale_decrease_button'),
                      label: 'A-',
                      tooltip: 'Perkecil ukuran teks',
                      enabled: textScale > PreferencesService.minTextScale,
                      onTap: textScaleNotifier.zoomOut,
                    ),
                    Expanded(
                      child: Slider(
                        key: const Key('text_scale_slider'),
                        value: textScale,
                        min: PreferencesService.minTextScale,
                        max: PreferencesService.maxTextScale,
                        divisions: 9,
                        label: '${(textScale * 100).round()}%',
                        onChanged: textScaleNotifier.setScale,
                      ),
                    ),
                    _TextScaleStepButton(
                      key: const Key('text_scale_increase_button'),
                      label: 'A+',
                      tooltip: 'Perbesar ukuran teks',
                      enabled: textScale < PreferencesService.maxTextScale,
                      onTap: textScaleNotifier.zoomIn,
                    ),
                  ],
                ),
                Text(
                  'Rentang aman 85%–130%. Pintasan desktop: Ctrl + / - / 0 atau Ctrl + Scroll.',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TextScaleStepButton extends StatelessWidget {
  const _TextScaleStepButton({
    super.key,
    required this.label,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 40,
            height: 36,
            child: Center(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  color: enabled
                      ? theme.colorScheme.onSurface
                      : semantic.textSecondary.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
