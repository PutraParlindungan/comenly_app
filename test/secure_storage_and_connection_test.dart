import 'dart:convert';
import 'dart:typed_data';

import 'package:comenly/data/local/secure_storage_service.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/domain/services/connection_test_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _MockHandler =
    Future<ResponseBody> Function(RequestOptions options);

class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this.handler);

  final _MockHandler handler;
  final List<RequestOptions> recordedRequests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    recordedRequests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('SecureStorageService & ByokConfig', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
    });

    test('saves, trims, reads, and clears BYOK keys securely', () async {
      final service = SecureStorageService();

      expect((await service.readConfig()).isConfigured, isFalse);

      await service.saveConfig(
        const ByokConfig(
          youtubeApiKey: '  AIza-test-youtube  ',
          aiProvider: AiProviderType.groq,
          aiApiKey: '  gsk-test-groq  ',
        ),
      );

      final loaded = await service.readConfig();
      expect(loaded.youtubeApiKey, 'AIza-test-youtube');
      expect(loaded.aiProvider, AiProviderType.groq);
      expect(loaded.aiApiKey, 'gsk-test-groq');
      expect(loaded.isConfigured, isTrue);

      await service.clearAllKeys();
      final cleared = await service.readConfig();
      expect(cleared.youtubeApiKey, isEmpty);
      expect(cleared.aiApiKey, isEmpty);
      expect(cleared.aiProvider, AiProviderType.gemini);
      expect(cleared.isConfigured, isFalse);
    });

    test('ByokConfig.toString redacts raw API keys', () {
      const config = ByokConfig(
        youtubeApiKey: 'SUPER_SECRET_YT_KEY',
        aiProvider: AiProviderType.gemini,
        aiApiKey: 'SUPER_SECRET_AI_KEY',
      );

      final text = config.toString();
      expect(text, isNot(contains('SUPER_SECRET_YT_KEY')));
      expect(text, isNot(contains('SUPER_SECRET_AI_KEY')));
      expect(text, contains('***'));
    });
  });

  group('ConnectionTestService', () {
    test(
      'sends YouTube and Gemini keys via x-goog-api-key header (never in URL query)',
      () async {
        final adapter = _MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'ok': true}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });
        final dio = Dio()..httpClientAdapter = adapter;
        final service = ConnectionTestService(dio: dio);

        final result = await service.testAll(
          const ByokConfig(
            youtubeApiKey: 'yt-key-abc',
            aiProvider: AiProviderType.gemini,
            aiApiKey: 'gem-key-xyz',
          ),
        );

        expect(result.allValid, isTrue);
        expect(adapter.recordedRequests, hasLength(2));

        final ytReq = adapter.recordedRequests.firstWhere(
          (r) => r.uri.host == 'www.googleapis.com',
        );
        expect(ytReq.uri.scheme, 'https');
        expect(ytReq.headers['x-goog-api-key'], 'yt-key-abc');
        expect(ytReq.uri.queryParameters.containsKey('key'), isFalse);

        final gemReq = adapter.recordedRequests.firstWhere(
          (r) => r.uri.host == 'generativelanguage.googleapis.com',
        );
        expect(gemReq.uri.scheme, 'https');
        expect(gemReq.headers['x-goog-api-key'], 'gem-key-xyz');
        expect(gemReq.uri.queryParameters.containsKey('key'), isFalse);
      },
    );

    test('sends Groq key via Authorization Bearer header', () async {
      final adapter = _MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({'data': []}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = ConnectionTestService(dio: dio);

      final check = await service.testAiKey(
        AiProviderType.groq,
        'gsk-test-token',
      );

      expect(check.isValid, isTrue);
      expect(adapter.recordedRequests.single.uri.host, 'api.groq.com');
      expect(
        adapter.recordedRequests.single.headers['Authorization'],
        'Bearer gsk-test-token',
      );
    });

    test('maps 403/429 and timeout/offline errors safely without leaking keys or URLs', () async {
      final adapter = _MockHttpClientAdapter((options) async {
        if (options.uri.host == 'www.googleapis.com') {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {
                'errors': [
                  {'reason': 'quotaExceeded'},
                ],
              },
            }),
            403,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({'error': 'invalid'}),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final service = ConnectionTestService(dio: dio);

      final result = await service.testAll(
        const ByokConfig(
          youtubeApiKey: 'secret-yt-999',
          aiProvider: AiProviderType.groq,
          aiApiKey: 'secret-groq-888',
        ),
      );

      expect(result.youtube.isValid, isFalse);
      expect(result.youtube.message, contains('Kuota'));
      expect(result.youtube.message, isNot(contains('secret-yt-999')));
      expect(result.youtube.message, isNot(contains('googleapis.com')));

      expect(result.ai.isValid, isFalse);
      expect(result.ai.message, contains('ditolak'));
      expect(result.ai.message, isNot(contains('secret-groq-888')));
      expect(result.ai.message, isNot(contains('api.groq.com')));
    });

    test('maps timeout and cancel exceptions cleanly', () async {
      final timeoutAdapter = _MockHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        );
      });
      final service = ConnectionTestService(
        dio: Dio()..httpClientAdapter = timeoutAdapter,
      );

      final timeoutRes = await service.testYoutubeKey('yt-key');
      expect(timeoutRes.isValid, isFalse);
      expect(timeoutRes.message, contains('timeout'));

      final cancelToken = CancelToken()..cancel();
      final cancelRes = await service.testYoutubeKey(
        'yt-key',
        cancelToken: cancelToken,
      );
      expect(cancelRes.isValid, isFalse);
      expect(cancelRes.message, contains('dibatalkan'));
    });
  });
}
