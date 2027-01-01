/// Metadata describing a video or discussion thread fetched from a source adapter.
class VideoMetadata {
  const VideoMetadata({
    required this.videoId,
    required this.title,
    required this.channelName,
    required this.thumbnailUrl,
    this.platformId = 'youtube',
    this.sourceUrl = '',
    this.totalCommentCount,
    this.publishedAt,
  });

  final String videoId;
  final String title;
  final String channelName;
  final String thumbnailUrl;
  final String platformId;
  final String sourceUrl;
  final int? totalCommentCount;
  final DateTime? publishedAt;

  /// Canonical URL for refreshing this item without hardcoding platform URLs in UI.
  String get effectiveSourceUrl {
    final trimmed = sourceUrl.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (platformId == 'youtube' && videoId.isNotEmpty) {
      return 'https://www.youtube.com/watch?v=$videoId';
    }
    return '';
  }

  factory VideoMetadata.fromYouTubeJson(
    Map<String, dynamic> item, {
    String? sourceUrl,
  }) {
    final snippet = (item['snippet'] as Map<String, dynamic>?) ?? const {};
    final statistics =
        (item['statistics'] as Map<String, dynamic>?) ?? const {};
    final thumbnails =
        (snippet['thumbnails'] as Map<String, dynamic>?) ?? const {};

    String pickThumbnail() {
      for (final key in const ['high', 'medium', 'default']) {
        final entry = thumbnails[key];
        if (entry is Map<String, dynamic>) {
          final url = entry['url'];
          if (url is String && url.isNotEmpty) {
            return url;
          }
        }
      }
      return '';
    }

    final rawCount = statistics['commentCount'];
    final parsedCount = rawCount is String
        ? int.tryParse(rawCount)
        : (rawCount is int ? rawCount : null);

    final rawPublished = snippet['publishedAt'];
    final parsedPublished =
        rawPublished is String ? DateTime.tryParse(rawPublished) : null;

    final id = (item['id'] as String?) ?? '';
    final resolvedUrl = (sourceUrl != null && sourceUrl.trim().isNotEmpty)
        ? sourceUrl.trim()
        : (id.isNotEmpty ? 'https://www.youtube.com/watch?v=$id' : '');

    return VideoMetadata(
      videoId: id,
      title: ((snippet['title'] as String?) ?? '').trim(),
      channelName: ((snippet['channelTitle'] as String?) ?? '').trim(),
      thumbnailUrl: pickThumbnail(),
      platformId: 'youtube',
      sourceUrl: resolvedUrl,
      totalCommentCount: parsedCount,
      publishedAt: parsedPublished,
    );
  }
}
