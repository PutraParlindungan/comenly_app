import 'package:dio/dio.dart';

import '../../domain/services/prompt_builder.dart';
import '../models/byok_config.dart';

/// Provider-agnostic contract for generating structured JSON summaries from an LLM.
abstract class LlmProvider {
  AiProviderType get providerType;
  String get modelName;

  Future<String> generateJson(
    LlmPrompt prompt, {
    CancelToken? cancelToken,
  });
}
