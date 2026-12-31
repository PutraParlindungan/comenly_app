import '../../data/models/byok_config.dart';

/// Metadata for a selectable LLM model option per provider.
class AiModelOption {
  const AiModelOption({
    required this.id,
    required this.label,
    required this.description,
    required this.provider,
  });

  final String id;
  final String label;
  final String description;
  final AiProviderType provider;
}

/// Centralized catalog of supported LLM models so UI Settings and providers
/// share a single source of truth instead of hardcoding model IDs.
abstract final class AiModels {
  static const String defaultGeminiModel = 'gemini-helium';
  static const String defaultGroqModel = 'llama-3.3-70b-versatile';

  static const List<AiModelOption> geminiModels = [
    AiModelOption(
      id: 'gemini-helium',
      label: 'Gemini Helium (Default)',
      description: 'Cepat, akurat, dan hemat token untuk ringkasan harian.',
      provider: AiProviderType.gemini,
    ),
    AiModelOption(
      id: 'gemini-4-hydrogen',
      label: 'Gemini 4 Hydrogen',
      description: 'Alternatif seimbang untuk pemahaman nuansa & sarkasme.',
      provider: AiProviderType.gemini,
    ),
    AiModelOption(
      id: 'gemini-3.5-flash-lite',
      label: 'Gemini 3.5 Flash-Lite',
      description: 'Paling ringan dan hemat kuota untuk volume tinggi.',
      provider: AiProviderType.gemini,
    ),
  ];

  static const List<AiModelOption> groqModels = [
    AiModelOption(
      id: 'llama-3.3-70b-versatile',
      label: 'Llama 3.3 70B Versatile (Default)',
      description: 'Akurat memahami konteks Indonesia dan output JSON.',
      provider: AiProviderType.groq,
    ),
    AiModelOption(
      id: 'llama-3.1-8b-instant',
      label: 'Llama 3.1 8B Instant',
      description: 'Sangat cepat dan hemat batas token gratis Groq.',
      provider: AiProviderType.groq,
    ),
  ];

  static List<AiModelOption> forProvider(AiProviderType provider) {
    return switch (provider) {
      AiProviderType.gemini => geminiModels,
      AiProviderType.groq => groqModels,
    };
  }

  static String defaultFor(AiProviderType provider) {
    return switch (provider) {
      AiProviderType.gemini => defaultGeminiModel,
      AiProviderType.groq => defaultGroqModel,
    };
  }
}
