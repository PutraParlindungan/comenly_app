import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/dio_error_mapper.dart';
import '../../data/models/byok_config.dart';

/// Outcome of validating a single external API key.
class ServiceCheckResult {
  const ServiceCheckResult({
    required this.serviceName,
    required this.isValid,
    required this.message,
  });

  final String serviceName;
  final bool isValid;
  final String message;
}

/// Combined outcome of testing YouTube and the selected AI provider keys.
class ConnectionTestResult {
  const ConnectionTestResult({
    required this.youtube,
    required this.ai,
  });

  final ServiceCheckResult youtube;
  final ServiceCheckResult ai;

  bool get allValid => youtube.isValid && ai.isValid;
}

/// Validates BYOK API keys against minimal-quota HTTPS endpoints using headers
/// so keys never appear in request URLs or error diagnostics.
class ConnectionTestService {
  ConnectionTestService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                sendTimeout: const Duration(seconds: 15),
              ),
            );

  static const String _youtubeCheckUrl =
      'https://www.googleapis.com/youtube/v3/videos';
  static const String _geminiModelsUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const String _groqModelsUrl =
      'https://api.groq.com/openai/v1/models';
  static const Duration _checkTimeout = Duration(seconds: 15);

  final Dio _dio;

  Future<ConnectionTestResult> testAll(
    ByokConfig config, {
    CancelToken? cancelToken,
  }) async {
    final results = await Future.wait<ServiceCheckResult>([
      testYoutubeKey(config.youtubeApiKey, cancelToken: cancelToken),
      testAiKey(
        config.aiProvider,
        config.aiApiKey,
        cancelToken: cancelToken,
      ),
    ]);

    return ConnectionTestResult(
      youtube: results[0],
      ai: results[1],
    );
  }

  Future<ServiceCheckResult> testYoutubeKey(
    String rawKey, {
    CancelToken? cancelToken,
  }) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      return const ServiceCheckResult(
        serviceName: 'YouTube',
        isValid: false,
        message: 'YouTube API Key belum diisi.',
      );
    }

    try {
      // Fetches only video ID (1 quota unit) while passing key via header.
      final response = await _dio.get<dynamic>(
        _youtubeCheckUrl,
        queryParameters: const {
          'part': 'id',
          'id': 'dQw4w9WgXcQ',
        },
        options: Options(
          headers: {'x-goog-api-key': key},
          sendTimeout: _checkTimeout,
          receiveTimeout: _checkTimeout,
        ),
        cancelToken: cancelToken,
      );

      if (_isSuccessStatus(response.statusCode)) {
        return const ServiceCheckResult(
          serviceName: 'YouTube',
          isValid: true,
          message: 'Koneksi YouTube valid.',
        );
      }

      return const ServiceCheckResult(
        serviceName: 'YouTube',
        isValid: false,
        message: 'Respons YouTube tidak sesuai. Coba lagi nanti.',
      );
    } on DioException catch (error) {
      final mapped = _mapDioError(error, serviceName: 'YouTube');
      return ServiceCheckResult(
        serviceName: 'YouTube',
        isValid: false,
        message: mapped.userMessage,
      );
    }
  }

  Future<ServiceCheckResult> testAiKey(
    AiProviderType provider,
    String rawKey, {
    CancelToken? cancelToken,
  }) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      return ServiceCheckResult(
        serviceName: provider.label,
        isValid: false,
        message: '${provider.label} API Key belum diisi.',
      );
    }

    try {
      final Response<dynamic> response;
      switch (provider) {
        case AiProviderType.gemini:
          // Listing 1 model validates the key with 0 generation token cost.
          response = await _dio.get<dynamic>(
            _geminiModelsUrl,
            queryParameters: const {'pageSize': 1},
            options: Options(
              headers: {'x-goog-api-key': key},
              sendTimeout: _checkTimeout,
              receiveTimeout: _checkTimeout,
            ),
            cancelToken: cancelToken,
          );
        case AiProviderType.groq:
          response = await _dio.get<dynamic>(
            _groqModelsUrl,
            options: Options(
              headers: {'Authorization': 'Bearer $key'},
              sendTimeout: _checkTimeout,
              receiveTimeout: _checkTimeout,
            ),
            cancelToken: cancelToken,
          );
      }

      if (_isSuccessStatus(response.statusCode)) {
        return ServiceCheckResult(
          serviceName: provider.label,
          isValid: true,
          message: 'Koneksi ${provider.label} valid.',
        );
      }

      return ServiceCheckResult(
        serviceName: provider.label,
        isValid: false,
        message: 'Respons ${provider.label} tidak sesuai. Coba lagi nanti.',
      );
    } on DioException catch (error) {
      final mapped = _mapDioError(error, serviceName: provider.label);
      return ServiceCheckResult(
        serviceName: provider.label,
        isValid: false,
        message: mapped.userMessage,
      );
    }
  }

  bool _isSuccessStatus(int? statusCode) {
    return statusCode != null && statusCode >= 200 && statusCode < 300;
  }

  AppException _mapDioError(
    DioException error, {
    required String serviceName,
  }) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 403) {
      final reasons =
          DioErrorMapper.extractGoogleErrorReasons(error.response?.data);
      if (reasons.contains('quotaExceeded') ||
          reasons.contains('dailyLimitExceeded')) {
        return QuotaExceededException(
          'Kuota harian $serviceName sudah habis (403).',
        );
      }
    }

    // Connection checks send fixed minimal payloads, so HTTP 400 indicates a malformed key.
    return DioErrorMapper.map(
      error,
      serviceName: serviceName,
      treat400AsAuthError: true,
    );
  }
}
