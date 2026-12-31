import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Displays a responsive Soft Gate prompt when the user tries to summarize
/// without configured BYOK API keys:
/// - Mobile (< 600px): Modal Bottom Sheet
/// - Tablet / Desktop (>= 600px): Centered Dialog
Future<void> showSoftGate(
  BuildContext context, {
  required VoidCallback onOpenSettings,
}) {
  final isMobile =
      MediaQuery.sizeOf(context).width < AppBreakpoints.mobileMaxWidth;

  if (isMobile) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sectionGap,
              AppSpacing.xs,
              AppSpacing.sectionGap,
              AppSpacing.sectionGap,
            ),
            child: _SoftGateContent(
              onOpenSettings: () {
                Navigator.of(sheetContext).pop();
                onOpenSettings();
              },
              onDismiss: () => Navigator.of(sheetContext).pop(),
            ),
          ),
        );
      },
    );
  }

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sectionGap),
            child: _SoftGateContent(
              onOpenSettings: () {
                Navigator.of(dialogContext).pop();
                onOpenSettings();
              },
              onDismiss: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ),
      );
    },
  );
}

class _SoftGateContent extends StatelessWidget {
  const _SoftGateContent({
    required this.onOpenSettings,
    required this.onDismiss,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Perlu API Key dulu', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Comenly memakai sistem BYOK (gratis). Key cukup ditempel sekali di Setelan dan disimpan lokal secara terenkripsi di perangkatmu.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: semantic.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. YouTube Data API Key (Google Cloud)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '2. Gemini atau Groq API Key',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Mode Langsung Pakai (server): segera hadir.',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onOpenSettings,
            child: const Text('Atur API Key Sekarang'),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: onDismiss,
            child: const Text('Nanti Saja'),
          ),
        ),
      ],
    );
  }
}
