import 'package:dio/dio.dart';

import '../../core/constants/ai_models.dart';
import '../../core/errors/app_exception.dart';
import '../../core/errors/dio_error_mapper.dart';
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
  static const Duration _requestTimeout = Duration(seconds: 30);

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
          sendTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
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
    final statusCode = error.response?.statusCode;
    return DioErrorMapper.map(
      error,
      serviceName: 'Groq',
      timeoutMessage:
          'Koneksi ke Groq timeout. Periksa jaringan lalu coba lagi.',
      rateLimitMessage:
          'Kuota Groq habis atau batas permintaan tercapai (429).',
      authRejectedMessage:
          'API Key Groq ditolak atau model tidak tersedia (${statusCode ?? 401}).',
      fallbackMessage: 'Gagal merangkum dengan Groq. Silakan coba lagi.',
    );
  }
}
