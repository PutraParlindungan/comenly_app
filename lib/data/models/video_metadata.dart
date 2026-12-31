/// Metadata describing a video or discussion thread fetched from a source adapter.
class VideoMetadata {
  const VideoMetadata({
    required this.videoId,
    required this.title,
    required this.channelName,
    required this.thumbnailUrl,
    this.totalCommentCount,
    this.publishedAt,
  });

  final String videoId;
  final String title;
  final String channelName;
  final String thumbnailUrl;
  final int? totalCommentCount;
  final DateTime? publishedAt;

  factory VideoMetadata.fromYouTubeJson(Map<String, dynamic> item) {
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

    return VideoMetadata(
      videoId: (item['id'] as String?) ?? '',
      title: ((snippet['title'] as String?) ?? '').trim(),
      channelName: ((snippet['channelTitle'] as String?) ?? '').trim(),
      thumbnailUrl: pickThumbnail(),
      totalCommentCount: parsedCount,
      publishedAt: parsedPublished,
    );
  }
}
