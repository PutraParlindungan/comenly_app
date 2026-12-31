import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Neutral surface error card with a subtle 3px left accent strip and
/// contextual recovery action (Open Settings or Retry).
class CalmErrorCard extends StatelessWidget {
  const CalmErrorCard({
    super.key,
    required this.error,
    this.onOpenSettings,
    this.onRetry,
    this.onDismiss,
  });

  final AppException error;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final isKeyOrQuotaError =
        error is ApiKeyRejectedException || error is QuotaExceededException;
    final isRetryable = error is NetworkTimeoutException ||
        error is OfflineException ||
        error is InvalidAiResponseException ||
        error is UnexpectedApiException;

    final accentColor = switch (error) {
      InvalidUrlException() ||
      CommentsDisabledException() ||
      NoCommentsException() =>
        semantic.warning,
      _ => semantic.negative,
    };

    final title = switch (error) {
      InvalidUrlException() => 'Link YouTube tidak valid',
      VideoNotFoundException() => 'Video tidak ditemukan',
      CommentsDisabledException() => 'Komentar dimatikan',
      NoCommentsException() => 'Belum ada komentar',
      ApiKeyRejectedException() => 'API Key ditolak',
      QuotaExceededException() => 'Kuota API habis',
      NetworkTimeoutException() => 'Koneksi timeout',
      OfflineException() => 'Perangkat sedang offline',
      InvalidAiResponseException() => 'Respons AI tidak valid',
      RequestCancelledException() => 'Dibatalkan',
      UnexpectedApiException() => 'Gagal memproses permintaan',
    };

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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (onDismiss != null)
                          IconButton(
                            tooltip: 'Tutup pesan',
                            onPressed: onDismiss,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: semantic.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      error.userMessage,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if ((isKeyOrQuotaError && onOpenSettings != null) ||
                        (isRetryable && onRetry != null)) ...[
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          if (isKeyOrQuotaError && onOpenSettings != null)
                            TextButton(
                              key: const Key('error_open_settings_button'),
                              onPressed: onOpenSettings,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Buka Setelan →'),
                            ),
                          if (isRetryable && onRetry != null)
                            TextButton(
                              key: const Key('error_retry_button'),
                              onPressed: onRetry,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Coba Lagi →'),
                            ),
                        ],
                      ),
                    ],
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
