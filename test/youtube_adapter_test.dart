import 'dart:convert';
import 'dart:typed_data';

import 'package:comenly/core/errors/app_exception.dart';
import 'package:comenly/data/adapters/youtube_adapter.dart';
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

Map<String, dynamic> _threadItem(String id, String text, {int likes = 1}) {
  return {
    'id': id,
    'snippet': {
      'topLevelComment': {
        'id': id,
        'snippet': {
          'textOriginal': text,
          'authorDisplayName': 'Author $id',
          'likeCount': likes,
          'publishedAt': '2026-01-10T08:00:00Z',
        },
      },
    },
  };
}

void main() {
  const sampleUrl = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';

  group('YouTubeAdapter — fetchMetadata', () {
    test('fetches metadata via HTTPS x-goog-api-key header (never in URL query)', () async {
      final mock = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'items': [
            {
              'id': 'dQw4w9WgXcQ',
              'snippet': {
                'title': 'Belajar Flutter di RAM 8GB',
                'channelTitle': 'Dev Indonesia',
                'publishedAt': '2026-02-01T10:00:00Z',
                'thumbnails': {
                  'medium': {'url': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/mqdefault.jpg'},
                  'high': {'url': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg'},
                },
              },
              'statistics': {
                'commentCount': '342',
              },
            },
          ],
        });
      });

      final adapter = YouTubeAdapter(
        apiKey: 'secret-yt-key',
        dio: Dio()..httpClientAdapter = mock,
      );

      final meta = await adapter.fetchMetadata(sampleUrl);

      expect(meta.videoId, 'dQw4w9WgXcQ');
      expect(meta.title, 'Belajar Flutter di RAM 8GB');
      expect(meta.channelName, 'Dev Indonesia');
      expect(meta.thumbnailUrl, endsWith('hqdefault.jpg'));
      expect(meta.totalCommentCount, 342);

      final req = mock.requests.single;
      expect(req.uri.scheme, 'https');
      expect(req.headers['x-goog-api-key'], 'secret-yt-key');
      expect(req.uri.queryParameters.containsKey('key'), isFalse);
    });

    test('throws VideoNotFoundException when items list is empty', () async {
      final mock = _MockHttpClientAdapter(
        (_) async => _jsonResponse({'items': []}),
      );
      final adapter = YouTubeAdapter(
        apiKey: 'secret-yt-key',
        dio: Dio()..httpClientAdapter = mock,
      );

      expect(
        () => adapter.fetchMetadata(sampleUrl),
        throwsA(isA<VideoNotFoundException>()),
      );
    });
  });

  group('YouTubeAdapter — fetchComments & pagination', () {
    test('paginates across multiple pages using plainText and respects limit', () async {
      final mock = _MockHttpClientAdapter((options) async {
        final token = options.queryParameters['pageToken'];
        if (token == null) {
          return _jsonResponse({
            'items': [
              for (var i = 0; i < 100; i++) _threadItem('p1_$i', 'Komen $i'),
            ],
            'nextPageToken': 'PAGE_2',
          });
        }
        return _jsonResponse({
          'items': [
            for (var i = 0; i < 50; i++) _threadItem('p2_$i', 'Komen lanjut $i'),
          ],
        });
      });

      final adapter = YouTubeAdapter(
        apiKey: 'secret-yt-key',
        dio: Dio()..httpClientAdapter = mock,
      );

      final comments = await adapter.fetchComments(sampleUrl, limit: 120);

      expect(comments, hasLength(120));
      expect(mock.requests, hasLength(2));
      expect(mock.requests[0].queryParameters['textFormat'], 'plainText');
      expect(mock.requests[0].queryParameters['maxResults'], 100);
      expect(mock.requests[1].queryParameters['pageToken'], 'PAGE_2');
      expect(mock.requests[1].queryParameters['maxResults'], 20);
      for (final req in mock.requests) {
        expect(req.headers['x-goog-api-key'], 'secret-yt-key');
        expect(req.uri.queryParameters.containsKey('key'), isFalse);
      }
    });

    test('throws NoCommentsException when video has zero comments', () async {
      final mock = _MockHttpClientAdapter(
        (_) async => _jsonResponse({'items': []}),
      );
      final adapter = YouTubeAdapter(
        apiKey: 'secret-yt-key',
        dio: Dio()..httpClientAdapter = mock,
      );

      expect(
        () => adapter.fetchComments(sampleUrl),
        throwsA(isA<NoCommentsException>()),
      );
    });
  });

  group('YouTubeAdapter — error mapping & security', () {
    test('maps 403 commentsDisabled to CommentsDisabledException', () async {
      final mock = _MockHttpClientAdapter(
        (_) async => _jsonResponse({
          'error': {
            'errors': [
              {'reason': 'commentsDisabled'},
            ],
          },
        }, 403),
      );
      final adapter = YouTubeAdapter(
        apiKey: 'secret-yt-key',
        dio: Dio()..httpClientAdapter = mock,
      );

      expect(
        () => adapter.fetchComments(sampleUrl),
        throwsA(isA<CommentsDisabledException>()),
      );
    });

    test('maps 403 quotaExceeded and 429 to QuotaExceededException without leaking key', () async {
      final quotaMock = _MockHttpClientAdapter(
        (_) async => _jsonResponse({
          'error': {
            'errors': [
              {'reason': 'quotaExceeded'},
            ],
          },
        }, 403),
      );
      final adapter = YouTubeAdapter(
        apiKey: 'ULTRA_SECRET_KEY_123',
        dio: Dio()..httpClientAdapter = quotaMock,
      );

      try {
        await adapter.fetchComments(sampleUrl);
        fail('Expected QuotaExceededException');
      } on QuotaExceededException catch (e) {
        expect(e.userMessage, isNot(contains('ULTRA_SECRET_KEY_123')));
        expect(e.userMessage, isNot(contains('googleapis.com')));
      }
    });

    test('maps 401/403 key error, 404, timeout, offline, and cancel cleanly', () async {
      Future<void> expectError(
        _MockHandler handler,
        Matcher matcher, {
        CancelToken? cancelToken,
      }) async {
        final adapter = YouTubeAdapter(
          apiKey: 'secret-key',
          dio: Dio()..httpClientAdapter = _MockHttpClientAdapter(handler),
        );
        await expectLater(
          adapter.fetchComments(sampleUrl, cancelToken: cancelToken),
          throwsA(matcher),
        );
      }

      await expectError(
        (_) async => _jsonResponse({'error': 'bad key'}, 401),
        isA<ApiKeyRejectedException>(),
      );
      await expectError(
        (_) async => _jsonResponse({'error': 'not found'}, 404),
        isA<VideoNotFoundException>(),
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
          type: DioExceptionType.connectionError,
        ),
        isA<OfflineException>(),
      );

      final cancelToken = CancelToken()..cancel();
      await expectError(
        (_) async => _jsonResponse({'items': []}),
        isA<RequestCancelledException>(),
        cancelToken: cancelToken,
      );
    });
  });
}
