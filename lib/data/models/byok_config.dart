import '../../core/constants/ai_models.dart';

/// Connection mode for fetching summaries.
/// [direct] is reserved for the future FastAPI backend ("Mode Langsung Pakai").
enum ConnectionMode {
  byok(label: 'BYOK (Aktif)'),
  direct(label: 'Langsung Pakai');

  const ConnectionMode({required this.label});

  final String label;
}

/// Supported LLM providers for BYOK mode.
enum AiProviderType {
  gemini(storageValue: 'gemini', label: 'Gemini'),
  groq(storageValue: 'groq', label: 'Groq');

  const AiProviderType({
    required this.storageValue,
    required this.label,
  });

  final String storageValue;
  final String label;

  static AiProviderType fromStorage(String? value) {
    return switch (value) {
      'groq' => AiProviderType.groq,
      _ => AiProviderType.gemini,
    };
  }
}

/// Local BYOK credentials loaded from encrypted secure storage.
class ByokConfig {
  const ByokConfig({
    this.youtubeApiKey = '',
    this.aiProvider = AiProviderType.gemini,
    this.aiApiKey = '',
    this.aiModel = '',
  });

  final String youtubeApiKey;
  final AiProviderType aiProvider;
  final String aiApiKey;
  final String aiModel;

  bool get hasYoutubeKey => youtubeApiKey.trim().isNotEmpty;
  bool get hasAiKey => aiApiKey.trim().isNotEmpty;
  bool get isConfigured => hasYoutubeKey && hasAiKey;

  /// Returns the selected model ID when still present in [AiModels],
  /// otherwise falls back safely to the provider's default model.
  String get effectiveAiModel {
    final trimmed = aiModel.trim();
    if (trimmed.isNotEmpty) {
      final supported = AiModels.forProvider(aiProvider);
      if (supported.any((option) => option.id == trimmed)) {
        return trimmed;
      }
    }
    return AiModels.defaultFor(aiProvider);
  }

  ByokConfig copyWith({
    String? youtubeApiKey,
    AiProviderType? aiProvider,
    String? aiApiKey,
    String? aiModel,
  }) {
    return ByokConfig(
      youtubeApiKey: youtubeApiKey ?? this.youtubeApiKey,
      aiProvider: aiProvider ?? this.aiProvider,
      aiApiKey: aiApiKey ?? this.aiApiKey,
      aiModel: aiModel ?? this.aiModel,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ByokConfig &&
            other.youtubeApiKey == youtubeApiKey &&
            other.aiProvider == aiProvider &&
            other.aiApiKey == aiApiKey &&
            other.aiModel == aiModel);
  }

  @override
  int get hashCode =>
      Object.hash(youtubeApiKey, aiProvider, aiApiKey, aiModel);

  // Redact secret values so accidental logging cannot leak raw API keys.
  @override
  String toString() {
    final ytMask = hasYoutubeKey ? '***' : '<empty>';
    final aiMask = hasAiKey ? '***' : '<empty>';
    return 'ByokConfig(youtubeApiKey: $ytMask, aiProvider: ${aiProvider.storageValue}, aiModel: $effectiveAiModel, aiApiKey: $aiMask)';
  }
}
