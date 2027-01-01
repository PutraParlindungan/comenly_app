import 'dart:io';

import 'package:dio/dio.dart';

import 'app_exception.dart';

/// Centralizes Dio HTTP/network error mapping across YouTube, Gemini, Groq,
/// and connection checks so error handling stays consistent and never leaks
/// raw URLs, headers, or API keys to the UI.
abstract final class DioErrorMapper {
  static AppException map(
    DioException error, {
    required String serviceName,
    String? timeoutMessage,
    String? rateLimitMessage,
    String? authRejectedMessage,
    String? badRequestMessage,
    String? payloadTooLargeMessage,
    String? fallbackMessage,
    bool treat400AsAuthError = false,
  }) {
    if (error.type == DioExceptionType.cancel) {
      return const RequestCancelledException();
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return NetworkTimeoutException(
        timeoutMessage ??
            'Koneksi ke $serviceName timeout. Periksa jaringan lalu coba lagi.',
      );
    }

    if (error.type == DioExceptionType.connectionError ||
        error.error is SocketException) {
      return const OfflineException();
    }

    final statusCode = error.response?.statusCode;

    if (statusCode == 429) {
      return QuotaExceededException(
        rateLimitMessage ??
            'Kuota $serviceName habis atau batas permintaan tercapai (429).',
      );
    }

    if (statusCode == 413) {
      return UnexpectedApiException(
        payloadTooLargeMessage ??
            'Jumlah komentar terlalu besar untuk batas model $serviceName (413). Coba turunkan batas komentar ke 100 atau ganti model di Setelan.',
      );
    }

    if (statusCode == 401 || statusCode == 403) {
      return ApiKeyRejectedException(
        authRejectedMessage ??
            'API Key $serviceName ditolak atau belum aktif ($statusCode).',
      );
    }

    if (statusCode == 400) {
      if (treat400AsAuthError || _isGoogleInvalidKeyPayload(error.response?.data)) {
        return ApiKeyRejectedException(
          authRejectedMessage ??
              'API Key $serviceName tidak valid atau ditolak (400).',
        );
      }
      return UnexpectedApiException(
        badRequestMessage ??
            'Permintaan ditolak oleh $serviceName (400). Coba turunkan batas komentar atau periksa pilihan model di Setelan.',
      );
    }

    return UnexpectedApiException(
      fallbackMessage ??
          'Gagal menghubungi $serviceName. Periksa koneksi lalu coba lagi.',
    );
  }

  /// Extracts structured `reason` strings from Google REST API error payloads
  /// (e.g. `commentsDisabled`, `quotaExceeded`, `API_KEY_INVALID`).
  static Set<String> extractGoogleErrorReasons(dynamic data) {
    final reasons = <String>{};
    if (data is! Map) return reasons;

    final error = data['error'];
    if (error is! Map) return reasons;

    final errors = error['errors'];
    if (errors is List) {
      for (final item in errors) {
        if (item is Map && item['reason'] is String) {
          reasons.add(item['reason'] as String);
        }
      }
    }

    final details = error['details'];
    if (details is List) {
      for (final item in details) {
        if (item is Map && item['reason'] is String) {
          reasons.add(item['reason'] as String);
        }
      }
    }

    return reasons;
  }

  static bool _isGoogleInvalidKeyPayload(dynamic data) {
    final reasons = extractGoogleErrorReasons(data);
    return reasons.contains('API_KEY_INVALID') ||
        reasons.contains('keyInvalid');
  }
}
