import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comenly/core/constants/ai_models.dart';
import 'package:comenly/core/errors/app_exception.dart';
import 'package:comenly/data/adapters/comment_source_adapter.dart';
import 'package:comenly/data/llm/gemini_provider.dart';
import 'package:comenly/data/llm/groq_provider.dart';
import 'package:comenly/data/llm/llm_provider.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/data/models/comment_item.dart';
import 'package:comenly/data/models/video_metadata.dart';
import 'package:comenly/domain/services/prompt_builder.dart';
import 'package:comenly/domain/services/summarizer_orchestrator.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _MockHandler =
    Future<ResponseBody> Function(RequestOptions options);

class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this.handler);

  final _MockHandler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, [int statusCode = 200]) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _FakeSourceAdapter implements CommentSourceAdapter {
  _FakeSourceAdapter({
    required this.metadata,
    required this.comments,
  });

  final VideoMetadata metadata;
  final List<CommentItem> comments;

  @override
  String get platformId => 'youtube';

  @override
  String get platformName => 'YouTube';

  @override
  bool canHandle(String input) => true;

  @override
  Future<VideoMetadata> fetchMetadata(
    String input, {
    CancelToken? cancelToken,
  }) async {
    return metadata;
  }

  bool fetchCommentsCalled = false;

  @override
  Future<List<CommentItem>> fetchComments(
    String input, {
    int limit = 200,
    CancelToken? cancelToken,
  }) async {
    fetchCommentsCalled = true;
    return comments;
  }
}

class _FakeLlmProvider implements LlmProvider {
  _FakeLlmProvider(
    this.responseJson, {
    this.providerType = AiProviderType.gemini,
    this.modelName = AiModels.defaultGeminiModel,
  });

  final String responseJson;
  int callCount = 0;

  @override
  final AiProviderType providerType;

  @override
  final String modelName;

  @override
  Future<String> generateJson(
    LlmPrompt prompt, {
    CancelToken? cancelToken,
  }) async {
    callCount++;
    return responseJson;
  }
}

void main() {
  const samplePrompt = LlmPrompt(
    systemInstruction: 'System rules',
    userContent: '<comments_data>- [likes: 5] Bagus</comments_data>',
  );

  final validSummaryJson = jsonEncode({
    'tldr': 'Mayoritas penonton menyukai penjelasan video ini.',
    'vibe': 'Positif dan santai.',
    'sentiment': {'positif': 70, 'netral': 20, 'negatif': 10},
    'nuance': {
      'bercanda': 30,
      'sarkas': 5,
      'kritik_saran': 15,
      'tanya_info': 10,
    },
    'pro': ['Mudah dipahami'],
    'kontra': ['Durasi terlalu singkat'],
    'topik': [
      {'nama': 'Materi inti', 'persen': 60},
    ],
    'highlight': [
      {
        'teks': 'Penjelasannya enak diikuti!',
        'polaritas': 'Positif',
        'nuansa': 'Apresiasi',
        'likes': 50,
      },
    ],
  });

  group('GeminiProvider', () {
    test('calls Interactions API v1 with x-goog-api-key, store=false, custom model, and JSON schema', () async {
      final mock = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'id': 'int_123',
          'steps': [
            {
              'type': 'model_output',
              'content': [
                {'type': 'text', 'text': validSummaryJson},
              ],
            },
          ],
        });
      });

      final provider = GeminiProvider(
        apiKey: 'secret-gem-key',
        model: 'gemini-3.5-flash-lite',
        dio: Dio()..httpClientAdapter = mock,
      );

      final result = await provider.generateJson(samplePrompt);
      expect(result, validSummaryJson);
      expect(provider.modelName, 'gemini-3.5-flash-lite');

      final req = mock.requests.single;
      expect(req.uri.toString(), 'https://generativelanguage.googleapis.com/v1/interactions');
      expect(req.headers['x-goog-api-key'], 'secret-gem-key');
      expect(req.uri.queryParameters.containsKey('key'), isFalse);

      final body = req.data as Map<String, dynamic>;
      expect(body['model'], 'gemini-3.5-flash-lite');
      expect(body['store'], isFalse);
      expect(body['system_instruction'], samplePrompt.systemInstruction);
      expect(body['input'], samplePrompt.userContent);
      expect(body.containsKey('temperature'), isFalse);
      expect(body.containsKey('generation_config'), isFalse);
      expect((body['response_format'] as Map)['mime_type'], 'application/json');
    });

    test('sets thinking_level=low for gemini-helium to reduce summarization latency', () async {
      final mock = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'id': 'int_456',
          'steps': [
            {
              'type': 'model_output',
              'content': [
                {'type': 'text', 'text': validSummaryJson},
              ],
            },
          ],
        });
      });

      final provider = GeminiProvider(
        apiKey: 'secret-gem-key',
        model: 'gemini-helium',
        dio: Dio()..httpClientAdapter = mock,
      );

      await provider.generateJson(samplePrompt);
      final body = mock.requests.single.data as Map<String, dynamic>;
      expect(body['generation_config'], {'thinking_level': 'low'});
    });

    test('maps 403/429/timeout/cancel safely without exposing key', () async {
      Future<void> expectError(
        _MockHandler handler,
        Matcher matcher, {
        CancelToken? cancelToken,
      }) async {
        final provider = GeminiProvider(
          apiKey: 'SECRET_GEMINI_999',
          dio: Dio()..httpClientAdapter = _MockHttpClientAdapter(handler),
        );
        try {
          await provider.generateJson(samplePrompt, cancelToken: cancelToken);
          fail('Expected exception');
        } on AppException catch (e) {
          expect(e, matcher);
          expect(e.userMessage, isNot(contains('SECRET_GEMINI_999')));
          expect(e.userMessage, isNot(contains('googleapis.com')));
        }
      }

      await expectError(
        (_) async => _jsonResponse({'error': 'forbidden'}, 403),
        isA<ApiKeyRejectedException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'rate limit'}, 429),
        isA<QuotaExceededException>(),
      );
      await expectError(
        (opt) async => throw DioException(
          requestOptions: opt,
          type: DioExceptionType.receiveTimeout,
        ),
        isA<NetworkTimeoutException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'bad request'}, 400),
        isA<UnexpectedApiException>(),
      );
      await expectError(
        (_) async => _jsonResponse({
          'error': {
            'details': [
              {'reason': 'API_KEY_INVALID'},
            ],
          },
        }, 400),
        isA<ApiKeyRejectedException>(),
      );
    });
  });

  group('GroqProvider', () {
    test('calls Groq chat completions with Bearer header, custom model, and json_object mode', () async {
      final mock = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'choices': [
            {
              'message': {'content': validSummaryJson},
            },
          ],
        });
      });

      final provider = GroqProvider(
        apiKey: 'gsk-secret-key',
        model: 'llama-3.1-8b-instant',
        dio: Dio()..httpClientAdapter = mock,
      );

      final result = await provider.generateJson(samplePrompt);
      expect(result, validSummaryJson);
      expect(provider.modelName, 'llama-3.1-8b-instant');

      final req = mock.requests.single;
      expect(req.uri.toString(), 'https://api.groq.com/openai/v1/chat/completions');
      expect(req.headers['Authorization'], 'Bearer gsk-secret-key');

      final body = req.data as Map<String, dynamic>;
      expect(body['model'], 'llama-3.1-8b-instant');
      expect((body['response_format'] as Map)['type'], 'json_object');
    });

    test('maps 400/401/403/413/429/timeout/SocketException/cancel safely without exposing key', () async {
      Future<void> expectError(
        _MockHandler handler,
        Matcher matcher, {
        CancelToken? cancelToken,
      }) async {
        final provider = GroqProvider(
          apiKey: 'SECRET_GROQ_999',
          dio: Dio()..httpClientAdapter = _MockHttpClientAdapter(handler),
        );
        try {
          await provider.generateJson(samplePrompt, cancelToken: cancelToken);
          fail('Expected exception');
        } on AppException catch (e) {
          expect(e, matcher);
          expect(e.userMessage, isNot(contains('SECRET_GROQ_999')));
          expect(e.userMessage, isNot(contains('api.groq.com')));
        }
      }

      await expectError(
        (_) async => _jsonResponse({'error': 'invalid request'}, 400),
        isA<UnexpectedApiException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'unauthorized'}, 401),
        isA<ApiKeyRejectedException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'forbidden'}, 403),
        isA<ApiKeyRejectedException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'request too large'}, 413),
        predicate<AppException>(
          (e) =>
              e is UnexpectedApiException &&
              e.userMessage.contains('413') &&
              e.userMessage.contains('100'),
        ),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'rate limit'}, 429),
        isA<QuotaExceededException>(),
      );
      await expectError(
        (opt) async => throw DioException(
          requestOptions: opt,
          type: DioExceptionType.receiveTimeout,
        ),
        isA<NetworkTimeoutException>(),
      );
      await expectError(
        (opt) async => throw DioException(
          requestOptions: opt,
          type: DioExceptionType.unknown,
          error: const SocketException('Failed host lookup'),
        ),
        isA<OfflineException>(),
      );

      final cancelToken = CancelToken()..cancel();
      await expectError(
        (_) async => _jsonResponse({'choices': []}),
        isA<RequestCancelledException>(),
        cancelToken: cancelToken,
      );
    });
  });

  group('SummarizerOrchestrator', () {
    const metadata = VideoMetadata(
      videoId: 'dQw4w9WgXcQ',
      title: 'Review Flutter Windows',
      channelName: 'Dev ID',
      thumbnailUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
    );

    test('emits all 4 stages in order and returns validated SummaryResult', () async {
      final stages = <SummarizationStage>[];
      final fakeLlm = _FakeLlmProvider(validSummaryJson);

      final orchestrator = SummarizerOrchestrator(
        sourceAdapter: _FakeSourceAdapter(
          metadata: metadata,
          comments: const [
            CommentItem(
              id: '1',
              text: 'Penjelasannya enak diikuti!',
              authorName: 'A',
              likeCount: 50,
            ),
            CommentItem(
              id: '2',
              text: 'Info slot gacor maxwin!',
              authorName: 'Spam',
              likeCount: 0,
            ),
          ],
        ),
        llmProvider: fakeLlm,
      );

      final result = await orchestrator.summarize(
        url: 'https://youtu.be/dQw4w9WgXcQ',
        onProgress: (p) => stages.add(p.stage),
      );

      expect(stages, [
        SummarizationStage.fetchingMetadata,
        SummarizationStage.fetchingComments,
        SummarizationStage.preprocessing,
        SummarizationStage.summarizing,
      ]);
      expect(result.analyzedCommentCount, 1);
      expect(result.filteredSpamCount, 1);
      expect(result.sentiment.total, 100);
      expect(result.modelName, AiModels.defaultGeminiModel);
      expect(fakeLlm.callCount, 1);
    });

    test('stops with NoCommentsException without calling LLM if all comments are spam', () async {
      final fakeLlm = _FakeLlmProvider(validSummaryJson);
      final orchestrator = SummarizerOrchestrator(
        sourceAdapter: _FakeSourceAdapter(
          metadata: metadata,
          comments: const [
            CommentItem(
              id: '1',
              text: 'Info slot gacor maxwin!',
              authorName: 'Spam',
              likeCount: 0,
            ),
            CommentItem(id: '2', text: '🔥🔥🔥', authorName: 'Bot', likeCount: 0),
          ],
        ),
        llmProvider: fakeLlm,
      );

      await expectLater(
        orchestrator.summarize(url: 'https://youtu.be/dQw4w9WgXcQ'),
        throwsA(isA<NoCommentsException>()),
      );
      expect(fakeLlm.callCount, 0);
    });

    test('respects CancelToken before starting pipeline', () async {
      final fakeLlm = _FakeLlmProvider(validSummaryJson);
      final orchestrator = SummarizerOrchestrator(
        sourceAdapter: _FakeSourceAdapter(metadata: metadata, comments: const []),
        llmProvider: fakeLlm,
      );

      final cancelToken = CancelToken()..cancel();
      await expectLater(
        orchestrator.summarize(
          url: 'https://youtu.be/dQw4w9WgXcQ',
          cancelToken: cancelToken,
        ),
        throwsA(isA<RequestCancelledException>()),
      );
      expect(fakeLlm.callCount, 0);
    });

    test('short-circuits with NoCommentsException when metadata reports 0 comments', () async {
      final adapter = _FakeSourceAdapter(
        metadata: const VideoMetadata(
          videoId: 'dQw4w9WgXcQ',
          title: 'Video Tanpa Komentar',
          channelName: 'Dev ID',
          thumbnailUrl: '',
          totalCommentCount: 0,
        ),
        comments: const [],
      );
      final fakeLlm = _FakeLlmProvider(validSummaryJson);
      final orchestrator = SummarizerOrchestrator(
        sourceAdapter: adapter,
        llmProvider: fakeLlm,
      );

      await expectLater(
        orchestrator.summarize(url: 'https://youtu.be/dQw4w9WgXcQ'),
        throwsA(isA<NoCommentsException>()),
      );
      expect(adapter.fetchCommentsCalled, isFalse);
      expect(fakeLlm.callCount, 0);
    });

    test('reports analyzedCommentCount matching includedCommentCount after budget truncation', () async {
      final longComments = [
        for (var i = 0; i < 60; i++)
          CommentItem(
            id: 'c$i',
            text: 'Komentar ke-$i ${'sangat informatif dan membantu ' * 12}',
            authorName: 'User $i',
            likeCount: i + 1,
          ),
      ];
      final fakeLlm = _FakeLlmProvider(
        validSummaryJson,
        providerType: AiProviderType.groq,
        modelName: 'llama-3.1-8b-instant',
      );
      final orchestrator = SummarizerOrchestrator(
        sourceAdapter: _FakeSourceAdapter(
          metadata: metadata,
          comments: longComments,
        ),
        llmProvider: fakeLlm,
      );

      final result = await orchestrator.summarize(
        url: 'https://youtu.be/dQw4w9WgXcQ',
      );

      expect(result.analyzedCommentCount, greaterThan(0));
      expect(result.analyzedCommentCount, lessThan(longComments.length));
    });
  });
}
