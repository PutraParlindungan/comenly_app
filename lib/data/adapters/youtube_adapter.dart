import 'dart:math';

import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/youtube_url_validator.dart';
import '../models/comment_item.dart';
import '../models/video_metadata.dart';
import 'comment_source_adapter.dart';

/// YouTube Data API v3 implementation of [CommentSourceAdapter].
/// Sends the API key strictly via the `x-goog-api-key` HTTPS header so it never
/// appears in query strings, logs, or error diagnostics.
class YouTubeAdapter implements CommentSourceAdapter {
  YouTubeAdapter({
    required String apiKey,
    Dio? dio,
  })  : _apiKey = apiKey.trim(),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 20),
              ),
            );

  static const String _videosEndpoint =
      'https://www.googleapis.com/youtube/v3/videos';
  static const String _commentThreadsEndpoint =
      'https://www.googleapis.com/youtube/v3/commentThreads';

  static const int _maxPageSize = 100;
  static const int _minLimit = 1;
  static const int _maxLimit = 300;
  static const int _maxPages = 3;

  final String _apiKey;
  final Dio _dio;

  @override
  String get platformId => 'youtube';

  @override
  String get platformName => 'YouTube';

  @override
  bool canHandle(String input) => YoutubeUrlValidator.isValidUrl(input);

  @override
  Future<VideoMetadata> fetchMetadata(
    String input, {
    CancelToken? cancelToken,
  }) async {
    _ensureApiKey();
    final videoId = YoutubeUrlValidator.extractVideoId(input);

    try {
      final response = await _dio.get<dynamic>(
        _videosEndpoint,
        queryParameters: {
          'part': 'snippet,statistics',
          'id': videoId,
        },
        options: Options(headers: {'x-goog-api-key': _apiKey}),
        cancelToken: cancelToken,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const UnexpectedApiException(
          'Respons metadata YouTube tidak sesuai. Coba lagi nanti.',
        );
      }

      final items = data['items'];
      if (items is! List || items.isEmpty || items.first is! Map) {
        throw const VideoNotFoundException();
      }

      return VideoMetadata.fromYouTubeJson(
        Map<String, dynamic>.from(items.first as Map),
      );
    } on AppException {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  @override
  Future<List<CommentItem>> fetchComments(
    String input, {
    int limit = 200,
    CancelToken? cancelToken,
  }) async {
    _ensureApiKey();
    final videoId = YoutubeUrlValidator.extractVideoId(input);
    final targetLimit = limit.clamp(_minLimit, _maxLimit);

    final collected = <CommentItem>[];
    String? nextPageToken;

    for (var page = 0; page < _maxPages && collected.length < targetLimit; page++) {
      if (cancelToken?.isCancelled ?? false) {
        throw const RequestCancelledException();
      }

      final remaining = targetLimit - collected.length;
      final pageSize = min(_maxPageSize, remaining);

      try {
        final response = await _dio.get<dynamic>(
          _commentThreadsEndpoint,
          queryParameters: {
            'part': 'snippet',
            'videoId': videoId,
            'order': 'relevance',
            // Plain text avoids HTML entities/tags wasting LLM tokens downstream.
            'textFormat': 'plainText',
            'maxResults': pageSize,
            if (nextPageToken != null && nextPageToken.isNotEmpty)
              'pageToken': nextPageToken,
          },
          options: Options(headers: {'x-goog-api-key': _apiKey}),
          cancelToken: cancelToken,
        );

        final data = response.data;
        if (data is! Map<String, dynamic>) {
          throw const UnexpectedApiException(
            'Respons komentar YouTube tidak sesuai. Coba lagi nanti.',
          );
        }

        final items = data['items'];
        if (items is List) {
          for (final rawItem in items) {
            if (rawItem is Map) {
              collected.add(
                CommentItem.fromYouTubeThreadJson(
                  Map<String, dynamic>.from(rawItem),
                ),
              );
              if (collected.length >= targetLimit) break;
            }
          }
        }

        final token = data['nextPageToken'];
        if (token is! String || token.isEmpty) {
          break;
        }
        nextPageToken = token;
      } on AppException {
        rethrow;
      } on DioException catch (error) {
        throw _mapDioError(error);
      }
    }

    if (collected.isEmpty) {
      throw const NoCommentsException();
    }

    return collected;
  }

  void _ensureApiKey() {
    if (_apiKey.isEmpty) {
      throw const ApiKeyRejectedException(
        'YouTube API Key belum diisi. Atur key di Setelan terlebih dahulu.',
      );
    }
  }

  AppException _mapDioError(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const RequestCancelledException();
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const NetworkTimeoutException(
        'Koneksi ke YouTube timeout. Periksa jaringan lalu coba lagi.',
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return const OfflineException();
    }

    final statusCode = error.response?.statusCode;
    final reasons = _extractYouTubeErrorReasons(error.response?.data);

    if (statusCode == 403) {
      if (reasons.contains('commentsDisabled')) {
        return const CommentsDisabledException();
      }
      if (reasons.contains('quotaExceeded') ||
          reasons.contains('dailyLimitExceeded')) {
        return const QuotaExceededException(
          'Kuota harian YouTube Data API sudah habis (403).',
        );
      }
      return const ApiKeyRejectedException(
        'YouTube API Key ditolak atau YouTube Data API v3 belum aktif (403).',
      );
    }

    if (statusCode == 404 || reasons.contains('videoNotFound')) {
      return const VideoNotFoundException();
    }

    if (statusCode == 429) {
      return const QuotaExceededException(
        'Batas permintaan YouTube tercapai (429). Coba beberapa saat lagi.',
      );
    }

    if (statusCode == 400 || statusCode == 401) {
      return ApiKeyRejectedException(
        'YouTube API Key tidak valid atau ditolak ($statusCode).',
      );
    }

    return const UnexpectedApiException(
      'Gagal mengambil data dari YouTube. Periksa koneksi lalu coba lagi.',
    );
  }

  Set<String> _extractYouTubeErrorReasons(dynamic data) {
    final reasons = <String>{};
    if (data is Map) {
      final error = data['error'];
      if (error is Map) {
        final errors = error['errors'];
        if (errors is List) {
          for (final item in errors) {
            if (item is Map && item['reason'] is String) {
              reasons.add(item['reason'] as String);
            }
          }
        }
      }
    }
    return reasons;
  }
}
