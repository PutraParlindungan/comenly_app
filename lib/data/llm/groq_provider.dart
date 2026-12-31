import 'package:dio/dio.dart';

import '../../core/constants/ai_models.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/services/prompt_builder.dart';
import '../models/byok_config.dart';
import 'llm_provider.dart';

/// Groq OpenAI-compatible implementation of [LlmProvider] with JSON object mode.
class GroqProvider implements LlmProvider {
  GroqProvider({
    required String apiKey,
    String? model,
    Dio? dio,
  })  : _apiKey = apiKey.trim(),
        _modelName = (model != null && model.trim().isNotEmpty)
            ? model.trim()
            : AiModels.defaultGroqModel,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30),
              ),
            );

  static const String _chatCompletionsEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  final String _apiKey;
  final String _modelName;
  final Dio _dio;

  @override
  AiProviderType get providerType => AiProviderType.groq;

  @override
  String get modelName => _modelName;

  @override
  Future<String> generateJson(
    LlmPrompt prompt, {
    CancelToken? cancelToken,
  }) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyRejectedException(
        'Groq API Key belum diisi. Atur key di Setelan terlebih dahulu.',
      );
    }

    try {
      final response = await _dio.post<dynamic>(
        _chatCompletionsEndpoint,
        data: {
          'model': _modelName,
          'messages': [
            {'role': 'system', 'content': prompt.systemInstruction},
            {'role': 'user', 'content': prompt.userContent},
          ],
          'response_format': {'type': 'json_object'},
          'temperature': 0.2,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
        ),
        cancelToken: cancelToken,
      );

      final text = _extractResponseText(response.data);
      if (text.isEmpty) {
        throw const InvalidAiResponseException();
      }
      return text;
    } on AppException {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  String _extractResponseText(dynamic data) {
    if (data is! Map) return '';

    final choices = data['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map) {
        final message = first['message'];
        if (message is Map && message['content'] is String) {
          return (message['content'] as String).trim();
        }
      }
    }
    return '';
  }

  AppException _mapDioError(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const RequestCancelledException();
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const NetworkTimeoutException(
        'Koneksi ke Groq timeout. Periksa jaringan lalu coba lagi.',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const OfflineException();
    }

    final statusCode = error.response?.statusCode;
    if (statusCode == 429) {
      return const QuotaExceededException(
        'Kuota Groq habis atau batas permintaan tercapai (429).',
      );
    }
    if (statusCode == 400 || statusCode == 401 || statusCode == 403) {
      return ApiKeyRejectedException(
        'API Key Groq ditolak atau model tidak tersedia ($statusCode).',
      );
    }

    return const UnexpectedApiException(
      'Gagal merangkum dengan Groq. Silakan coba lagi.',
    );
  }
}
