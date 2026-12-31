import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/byok_config.dart';

/// Persists sensitive BYOK credentials using OS-backed encrypted storage
/// (Android KeyStore / Windows Credential Manager).
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              wOptions: WindowsOptions.defaultOptions,
            );

  static const String _youtubeApiKey = 'youtube_api_key';
  static const String _aiProviderKey = 'ai_provider';
  static const String _aiApiKey = 'ai_api_key';
  static const String _aiModelKey = 'ai_model';

  final FlutterSecureStorage _storage;

  Future<ByokConfig> readConfig() async {
    try {
      final results = await Future.wait<String?>([
        _storage.read(key: _youtubeApiKey),
        _storage.read(key: _aiProviderKey),
        _storage.read(key: _aiApiKey),
        _storage.read(key: _aiModelKey),
      ]);

      return ByokConfig(
        youtubeApiKey: (results[0] ?? '').trim(),
        aiProvider: AiProviderType.fromStorage(results[1]),
        aiApiKey: (results[2] ?? '').trim(),
        aiModel: (results[3] ?? '').trim(),
      );
    } on PlatformException {
      // Fall back to empty config instead of crashing startup if OS keystore fails.
      return const ByokConfig();
    }
  }

  Future<void> saveConfig(ByokConfig config) async {
    final youtubeKey = config.youtubeApiKey.trim();
    final aiKey = config.aiApiKey.trim();
    final aiModel = config.aiModel.trim();

    await Future.wait([
      if (youtubeKey.isEmpty)
        _storage.delete(key: _youtubeApiKey)
      else
        _storage.write(key: _youtubeApiKey, value: youtubeKey),
      _storage.write(
        key: _aiProviderKey,
        value: config.aiProvider.storageValue,
      ),
      if (aiKey.isEmpty)
        _storage.delete(key: _aiApiKey)
      else
        _storage.write(key: _aiApiKey, value: aiKey),
      if (aiModel.isEmpty)
        _storage.delete(key: _aiModelKey)
      else
        _storage.write(key: _aiModelKey, value: aiModel),
    ]);
  }

  Future<void> clearAllKeys() async {
    await Future.wait([
      _storage.delete(key: _youtubeApiKey),
      _storage.delete(key: _aiProviderKey),
      _storage.delete(key: _aiApiKey),
      _storage.delete(key: _aiModelKey),
    ]);
  }
}
