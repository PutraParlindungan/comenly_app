import '../../data/models/comment_item.dart';

/// Result of cleaning raw comments before sending them to an LLM provider.
class PreprocessedComments {
  const PreprocessedComments({
    required this.comments,
    required this.originalCount,
    required this.removedEmptyCount,
    required this.removedSpamCount,
    required this.removedDuplicateCount,
  });

  final List<CommentItem> comments;
  final int originalCount;
  final int removedEmptyCount;
  final int removedSpamCount;
  final int removedDuplicateCount;

  /// Total filtered entries reported to the UI (e.g. "18 spam difilter").
  int get filteredSpamCount =>
      removedEmptyCount + removedSpamCount + removedDuplicateCount;
}

/// Pure, deterministic comment cleaner that strips noise, repeated spam links,
/// and duplicates while capping individual length for safe LLM prompt budgets.
class CommentPreprocessor {
  const CommentPreprocessor();

  static final RegExp _zeroWidthRegex = RegExp(r'[\u200B-\u200D\uFEFF]');
  static final RegExp _multiSpaceRegex = RegExp(r'[ \t]+');
  static final RegExp _multiNewlineRegex = RegExp(r'\n{2,}');
  static final RegExp _alphanumericRegex =
      RegExp(r'[\p{L}\p{N}]', unicode: true);
  static final RegExp _urlRegex = RegExp(
    r'(?:https?:\/\/|www\.)[^\s]+',
    caseSensitive: false,
  );
  static final RegExp _promoSpamRegex = RegExp(
    r'\b(slot\s*gacor|maxwin|judol|situs\s*gacor|deposit\s*pulsa|sub4sub|subs\s*balik|saling\s*sub(?:scribe)?|cek\s*bio|kunjungi\s*profil|klik\s*link\s*di\s*bio)\b|(?:wa\.me\/|t\.me\/|bit\.ly\/|tinyurl\.com\/|linktr\.ee\/)',
    caseSensitive: false,
  );
  static final RegExp _repeatedCharRegex = RegExp(r'(\S)\1{11,}');
  static final RegExp _dedupeStripRegex =
      RegExp(r'[^\p{L}\p{N}\s]', unicode: true);

  PreprocessedComments process(
    List<CommentItem> rawComments, {
    int maxCommentLength = 500,
  }) {
    final normalizedTexts = <String>[
      for (final comment in rawComments) _normalizeText(comment.text),
    ];

    // Identify URLs repeated across 2+ comments so coordinated link spam is dropped.
    final urlCounts = <String, int>{};
    for (final text in normalizedTexts) {
      final uniqueUrlsInComment = _extractNormalizedUrls(text);
      for (final url in uniqueUrlsInComment) {
        urlCounts[url] = (urlCounts[url] ?? 0) + 1;
      }
    }
    final repeatedUrls = <String>{
      for (final entry in urlCounts.entries)
        if (entry.value >= 2) entry.key,
    };

    var removedEmptyCount = 0;
    var removedSpamCount = 0;
    var removedDuplicateCount = 0;

    final kept = <CommentItem>[];
    final seenIndexByKey = <String, int>{};

    for (var i = 0; i < rawComments.length; i++) {
      final original = rawComments[i];
      final normalized = normalizedTexts[i];

      if (_isEmptyOrMeaningless(normalized)) {
        removedEmptyCount++;
        continue;
      }

      if (_isSpam(normalized, repeatedUrls)) {
        removedSpamCount++;
        continue;
      }

      final dedupeKey = _buildDedupeKey(normalized);
      final cappedText = _capLength(normalized, maxCommentLength);
      final cleanedItem = original.copyWith(text: cappedText);

      final existingIndex = seenIndexByKey[dedupeKey];
      if (existingIndex != null) {
        removedDuplicateCount++;
        // Keep the higher-liked version as the representative comment.
        if (cleanedItem.likeCount > kept[existingIndex].likeCount) {
          kept[existingIndex] = cleanedItem;
        }
        continue;
      }

      seenIndexByKey[dedupeKey] = kept.length;
      kept.add(cleanedItem);
    }

    return PreprocessedComments(
      comments: List.unmodifiable(kept),
      originalCount: rawComments.length,
      removedEmptyCount: removedEmptyCount,
      removedSpamCount: removedSpamCount,
      removedDuplicateCount: removedDuplicateCount,
    );
  }

  String _normalizeText(String input) {
    return input
        .replaceAll(_zeroWidthRegex, '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(_multiSpaceRegex, ' ')
        .replaceAll(_multiNewlineRegex, '\n')
        .trim();
  }

  bool _isEmptyOrMeaningless(String text) {
    if (text.isEmpty) return true;
    final meaningfulChars = _alphanumericRegex.allMatches(text).length;
    return meaningfulChars < 3;
  }

  bool _isSpam(String text, Set<String> repeatedUrls) {
    final urls = _extractNormalizedUrls(text);
    if (urls.length >= 2) return true;
    if (urls.any(repeatedUrls.contains)) return true;

    if (_promoSpamRegex.hasMatch(text)) return true;

    if (_repeatedCharRegex.hasMatch(text)) {
      final withoutRepeats = text.replaceAll(_repeatedCharRegex, '').trim();
      if (_alphanumericRegex.allMatches(withoutRepeats).length < 6) {
        return true;
      }
    }

    return false;
  }

  Set<String> _extractNormalizedUrls(String text) {
    return {
      for (final match in _urlRegex.allMatches(text))
        match
            .group(0)!
            .toLowerCase()
            .replaceFirst(RegExp(r'[.,)!?\]]+$'), ''),
    };
  }

  String _buildDedupeKey(String text) {
    return text
        .toLowerCase()
        .replaceAll(_dedupeStripRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _capLength(String text, int maxLength) {
    if (maxLength <= 1 || text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - 1).trimRight()}…';
  }
}
