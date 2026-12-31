import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme_mode_provider.dart';
import '../../data/local/secure_storage_service.dart';
import '../../data/models/byok_config.dart';
import '../../domain/services/connection_test_service.dart';

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.read(preferencesServiceProvider).hasCompletedOnboarding();
  }

  Future<void> complete() async {
    state = true;
    await ref.read(preferencesServiceProvider).setOnboardingCompleted(true);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final connectionTestServiceProvider = Provider<ConnectionTestService>((ref) {
  return ConnectionTestService();
});

class ByokConfigNotifier extends AsyncNotifier<ByokConfig> {
  @override
  Future<ByokConfig> build() {
    return ref.read(secureStorageServiceProvider).readConfig();
  }

  Future<void> save(ByokConfig config) async {
    final sanitized = ByokConfig(
      youtubeApiKey: config.youtubeApiKey.trim(),
      aiProvider: config.aiProvider,
      aiApiKey: config.aiApiKey.trim(),
      aiModel: config.aiModel.trim(),
    );
    await ref.read(secureStorageServiceProvider).saveConfig(sanitized);
    state = AsyncData(sanitized);
  }

  Future<void> clear() async {
    await ref.read(secureStorageServiceProvider).clearAllKeys();
    state = const AsyncData(ByokConfig());
  }
}

final byokConfigProvider =
    AsyncNotifierProvider<ByokConfigNotifier, ByokConfig>(
  ByokConfigNotifier.new,
);
