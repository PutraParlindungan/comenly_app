import 'package:dio/dio.dart';

import '../models/comment_item.dart';
import '../models/video_metadata.dart';

/// Platform-agnostic contract for fetching discussion metadata and comments.
/// Separating metadata and comment fetches supports real multi-step loading progress
/// and makes adding future sources (e.g. Reddit, manual paste) non-disruptive.
abstract class CommentSourceAdapter {
  String get platformId;
  String get platformName;

  bool canHandle(String input);

  Future<VideoMetadata> fetchMetadata(
    String input, {
    CancelToken? cancelToken,
  });

  Future<List<CommentItem>> fetchComments(
    String input, {
    int limit = 200,
    CancelToken? cancelToken,
  });
}
