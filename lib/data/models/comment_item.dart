/// Normalized representation of a single comment fetched from any source adapter.
class CommentItem {
  const CommentItem({
    required this.id,
    required this.text,
    required this.authorName,
    required this.likeCount,
    this.publishedAt,
  });

  final String id;
  final String text;
  final String authorName;
  final int likeCount;
  final DateTime? publishedAt;

  CommentItem copyWith({
    String? id,
    String? text,
    String? authorName,
    int? likeCount,
    DateTime? publishedAt,
  }) {
    return CommentItem(
      id: id ?? this.id,
      text: text ?? this.text,
      authorName: authorName ?? this.authorName,
      likeCount: likeCount ?? this.likeCount,
      publishedAt: publishedAt ?? this.publishedAt,
    );
  }

  factory CommentItem.fromYouTubeThreadJson(Map<String, dynamic> item) {
    final threadSnippet =
        (item['snippet'] as Map<String, dynamic>?) ?? const {};
    final topLevel =
        (threadSnippet['topLevelComment'] as Map<String, dynamic>?) ?? const {};
    final commentSnippet =
        (topLevel['snippet'] as Map<String, dynamic>?) ?? const {};

    final rawLikes = commentSnippet['likeCount'];
    final likes = rawLikes is int
        ? rawLikes
        : (rawLikes is String ? int.tryParse(rawLikes) ?? 0 : 0);

    final rawPublished = commentSnippet['publishedAt'];
    final publishedAt =
        rawPublished is String ? DateTime.tryParse(rawPublished) : null;

    return CommentItem(
      id: (topLevel['id'] as String?) ?? (item['id'] as String?) ?? '',
      text: (commentSnippet['textOriginal'] as String?) ??
          (commentSnippet['textDisplay'] as String?) ??
          '',
      authorName: ((commentSnippet['authorDisplayName'] as String?) ?? '')
          .trim(),
      likeCount: likes < 0 ? 0 : likes,
      publishedAt: publishedAt,
    );
  }
}
