import 'package:dio/dio.dart';

import '../../core/constants/ai_models.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/services/prompt_builder.dart';
import '../models/byok_config.dart';
import 'llm_provider.dart';

/// Gemini implementation of [LlmProvider] using the stable Interactions API v1
/// with `store: false` for user privacy and strict JSON Schema structured output.
class GeminiProvider implements LlmProvider {
  GeminiProvider({
    required String apiKey,
    String? model,
    Dio? dio,
  })  : _apiKey = apiKey.trim(),
        _modelName = (model != null && model.trim().isNotEmpty)
            ? model.trim()
            : AiModels.defaultGeminiModel,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 120),
                sendTimeout: const Duration(seconds: 30),
              ),
            );

  static const String _interactionsEndpoint =
      'https://generativelanguage.googleapis.com/v1/interactions';

  final String _apiKey;
  final String _modelName;
  final Dio _dio;

  @override
  AiProviderType get providerType => AiProviderType.gemini;

  @override
  String get modelName => _modelName;

  @override
  Future<String> generateJson(
    LlmPrompt prompt, {
    CancelToken? cancelToken,
  }) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyRejectedException(
        'Gemini API Key belum diisi. Atur key di Setelan terlebih dahulu.',
      );
    }

    try {
      final thinkingLevel = AiModels.thinkingLevelFor(_modelName);

      // Uses header auth (never ?key= query) and omits deprecated sampling params.
      final response = await _dio.post<dynamic>(
        _interactionsEndpoint,
        data: {
          'model': _modelName,
          'system_instruction': prompt.systemInstruction,
          'input': prompt.userContent,
          'store': false,
          if (thinkingLevel != null)
            'generation_config': {'thinking_level': thinkingLevel},
          'response_format': {
            'type': 'text',
            'mime_type': 'application/json',
            'schema': PromptBuilder.responseJsonSchema,
          },
        },
        options: Options(
          headers: {
            'x-goog-api-key': _apiKey,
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

    final steps = data['steps'];
    if (steps is List) {
      final buffer = StringBuffer();
      for (final step in steps) {
        if (step is Map && step['type'] == 'model_output') {
          final content = step['content'];
          if (content is List) {
            for (final part in content) {
              if (part is Map &&
                  part['type'] == 'text' &&
                  part['text'] is String) {
                buffer.write(part['text'] as String);
              }
            }
          }
        }
      }
      final combined = buffer.toString().trim();
      if (combined.isNotEmpty) return combined;
    }

    final outputText = data['output_text'];
    if (outputText is String && outputText.trim().isNotEmpty) {
      return outputText.trim();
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
        'Koneksi ke Gemini timeout. Coba lagi atau pilih Gemini 3.5 Flash-Lite / Groq di Setelan.',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const OfflineException();
    }

    final statusCode = error.response?.statusCode;
    if (statusCode == 429) {
      return const QuotaExceededException(
        'Kuota Gemini habis atau batas permintaan tercapai (429).',
      );
    }
    if (statusCode == 400 || statusCode == 401 || statusCode == 403) {
      return ApiKeyRejectedException(
        'API Key Gemini ditolak atau model tidak tersedia ($statusCode).',
      );
    }

    return const UnexpectedApiException(
      'Gagal merangkum dengan Gemini. Silakan coba lagi.',
    );
  }
}
