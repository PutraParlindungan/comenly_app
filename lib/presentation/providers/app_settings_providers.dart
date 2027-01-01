import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme/theme_mode_provider.dart';
import '../../data/local/preferences_service.dart';
import '../../data/local/secure_storage_service.dart';
import '../../data/models/byok_config.dart';
import '../../domain/services/connection_test_service.dart';

/// Callback overridden by [ComenlyAppRoot] to cleanly rebuild the whole app
/// (equivalent to a browser/desktop reload) without wiping persisted local data.
final appReloadProvider = Provider<VoidCallback>((ref) => () {});

/// Persisted user text scale factor (0.85–1.30 in 5% steps).
class TextScaleNotifier extends Notifier<double> {
  @override
  double build() {
    return ref.read(preferencesServiceProvider).getTextScale();
  }

  Future<void> setScale(double value) async {
    final normalized = PreferencesService.normalizeTextScale(value);
    if (normalized == state) return;
    state = normalized;
    await ref.read(preferencesServiceProvider).setTextScale(normalized);
  }

  Future<void> zoomIn() => setScale(state + PreferencesService.textScaleStep);

  Future<void> zoomOut() => setScale(state - PreferencesService.textScaleStep);

  Future<void> reset() => setScale(PreferencesService.defaultTextScale);
}

final textScaleProvider = NotifierProvider<TextScaleNotifier, double>(
  TextScaleNotifier.new,
);

/// Dynamic app version read from platform metadata generated from pubspec.yaml.
class AppVersionInfo {
  const AppVersionInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
  });

  final String appName;
  final String version;
  final String buildNumber;

  String get displayVersion {
    if (version.isEmpty) return '';
    if (buildNumber.isEmpty) return 'Versi $version';
    return 'Versi $version (Build $buildNumber)';
  }
}

final appVersionProvider = FutureProvider<AppVersionInfo>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return AppVersionInfo(
      appName: info.appName.trim().isEmpty ? 'Comenly' : info.appName.trim(),
      version: info.version.trim(),
      buildNumber: info.buildNumber.trim(),
    );
  } catch (_) {
    // Graceful fallback in widget tests where platform channel isn't registered.
    return const AppVersionInfo(
      appName: 'Comenly',
      version: '',
      buildNumber: '',
    );
  }
});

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

/// Shared HTTP client reused across adapters, LLM providers, and connection tests
/// so sockets are pooled and cleanly closed when the ProviderScope is disposed.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  ref.onDispose(() => dio.close());
  return dio;
});

final connectionTestServiceProvider = Provider<ConnectionTestService>((ref) {
  return ConnectionTestService(dio: ref.watch(dioProvider));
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
