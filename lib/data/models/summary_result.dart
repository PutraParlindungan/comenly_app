import 'byok_config.dart';
import 'video_metadata.dart';

/// Layer 1 sentiment polarity percentages (always normalized to sum to 100).
class SentimentPolarity {
  const SentimentPolarity({
    required this.positif,
    required this.netral,
    required this.negatif,
  });

  final int positif;
  final int netral;
  final int negatif;

  int get total => positif + netral + negatif;

  /// Dominant polarity label used for history filtering and quick badges.
  String get dominantLabel {
    if (positif >= netral && positif >= negatif) return 'Positif';
    if (negatif >= positif && negatif >= netral) return 'Negatif';
    return 'Netral';
  }

  Map<String, dynamic> toJson() => {
        'positif': positif,
        'netral': netral,
        'negatif': negatif,
      };

  factory SentimentPolarity.fromJson(Map<String, dynamic> json) {
    return SentimentPolarity(
      positif: (json['positif'] as num?)?.round() ?? 0,
      netral: (json['netral'] as num?)?.round() ?? 0,
      negatif: (json['negatif'] as num?)?.round() ?? 0,
    );
  }
}

/// Layer 2 independent nuance percentages (each 0-100, not required to sum to 100).
class SentimentNuance {
  const SentimentNuance({
    required this.bercanda,
    required this.sarkas,
    required this.kritikSaran,
    required this.tanyaInfo,
  });

  final int bercanda;
  final int sarkas;
  final int kritikSaran;
  final int tanyaInfo;

  Map<String, dynamic> toJson() => {
        'bercanda': bercanda,
        'sarkas': sarkas,
        'kritik_saran': kritikSaran,
        'tanya_info': tanyaInfo,
      };

  factory SentimentNuance.fromJson(Map<String, dynamic> json) {
    return SentimentNuance(
      bercanda: (json['bercanda'] as num?)?.round() ?? 0,
      sarkas: (json['sarkas'] as num?)?.round() ?? 0,
      kritikSaran: (json['kritik_saran'] as num?)?.round() ?? 0,
      tanyaInfo: (json['tanya_info'] as num?)?.round() ?? 0,
    );
  }
}

/// Frequently discussed topic with its approximate share percentage.
class TopicItem {
  const TopicItem({
    required this.nama,
    required this.persen,
  });

  final String nama;
  final int persen;

  Map<String, dynamic> toJson() => {
        'nama': nama,
        'persen': persen,
      };

  factory TopicItem.fromJson(Map<String, dynamic> json) {
    return TopicItem(
      nama: ((json['nama'] as String?) ?? '').trim(),
      persen: ((json['persen'] as num?)?.round() ?? 0).clamp(0, 100),
    );
  }
}

/// Representative viewer comment quote with sentiment/nuance labels and likes.
class HighlightComment {
  const HighlightComment({
    required this.teks,
    required this.polaritas,
    required this.nuansa,
    required this.likes,
  });

  final String teks;
  final String polaritas;
  final String nuansa;
  final int likes;

  Map<String, dynamic> toJson() => {
        'teks': teks,
        'polaritas': polaritas,
        'nuansa': nuansa,
        'likes': likes,
      };

  factory HighlightComment.fromJson(Map<String, dynamic> json) {
    final likes = (json['likes'] as num?)?.round() ?? 0;
    return HighlightComment(
      teks: ((json['teks'] as String?) ?? '').trim(),
      polaritas: ((json['polaritas'] as String?) ?? 'Netral').trim(),
      nuansa: ((json['nuansa'] as String?) ?? '').trim(),
      likes: likes < 0 ? 0 : likes,
    );
  }
}

/// Validated structured analysis returned by an LLM provider.
class AiSummaryPayload {
  const AiSummaryPayload({
    required this.tldr,
    required this.vibe,
    required this.sentiment,
    required this.nuance,
    required this.pro,
    required this.kontra,
    required this.topik,
    required this.highlight,
  });

  final String tldr;
  final String vibe;
  final SentimentPolarity sentiment;
  final SentimentNuance nuance;
  final List<String> pro;
  final List<String> kontra;
  final List<TopicItem> topik;
  final List<HighlightComment> highlight;

  Map<String, dynamic> toJson() => {
        'tldr': tldr,
        'vibe': vibe,
        'sentiment': sentiment.toJson(),
        'nuance': nuance.toJson(),
        'pro': pro,
        'kontra': kontra,
        'topik': [for (final t in topik) t.toJson()],
        'highlight': [for (final h in highlight) h.toJson()],
      };

  factory AiSummaryPayload.fromJson(Map<String, dynamic> json) {
    return AiSummaryPayload(
      tldr: ((json['tldr'] as String?) ?? '').trim(),
      vibe: ((json['vibe'] as String?) ?? '').trim(),
      sentiment: SentimentPolarity.fromJson(
        Map<String, dynamic>.from((json['sentiment'] as Map?) ?? const {}),
      ),
      nuance: SentimentNuance.fromJson(
        Map<String, dynamic>.from((json['nuance'] as Map?) ?? const {}),
      ),
      pro: [
        for (final item in (json['pro'] as List?) ?? const [])
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ],
      kontra: [
        for (final item in (json['kontra'] as List?) ?? const [])
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ],
      topik: [
        for (final item in (json['topik'] as List?) ?? const [])
          if (item is Map)
            TopicItem.fromJson(Map<String, dynamic>.from(item)),
      ],
      highlight: [
        for (final item in (json['highlight'] as List?) ?? const [])
          if (item is Map)
            HighlightComment.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }
}

/// Complete summarization output ready for UI display and local history storage.
class SummaryResult {
  const SummaryResult({
    required this.videoMetadata,
    required this.analyzedCommentCount,
    required this.filteredSpamCount,
    required this.provider,
    required this.modelName,
    required this.createdAt,
    required this.payload,
  });

  final VideoMetadata videoMetadata;
  final int analyzedCommentCount;
  final int filteredSpamCount;
  final AiProviderType provider;
  final String modelName;
  final DateTime createdAt;
  final AiSummaryPayload payload;

  String get tldr => payload.tldr;
  String get vibe => payload.vibe;
  SentimentPolarity get sentiment => payload.sentiment;
  SentimentNuance get nuance => payload.nuance;
  List<String> get pro => payload.pro;
  List<String> get kontra => payload.kontra;
  List<TopicItem> get topik => payload.topik;
  List<HighlightComment> get highlight => payload.highlight;

  Map<String, dynamic> toJson() => {
        'videoMetadata': {
          'videoId': videoMetadata.videoId,
          'title': videoMetadata.title,
          'channelName': videoMetadata.channelName,
          'thumbnailUrl': videoMetadata.thumbnailUrl,
          'platformId': videoMetadata.platformId,
          'sourceUrl': videoMetadata.sourceUrl,
          'totalCommentCount': videoMetadata.totalCommentCount,
          'publishedAt': videoMetadata.publishedAt?.toIso8601String(),
        },
        'analyzedCommentCount': analyzedCommentCount,
        'filteredSpamCount': filteredSpamCount,
        'provider': provider.storageValue,
        'modelName': modelName,
        'createdAt': createdAt.toIso8601String(),
        'payload': payload.toJson(),
      };

  factory SummaryResult.fromJson(Map<String, dynamic> json) {
    final metaMap =
        Map<String, dynamic>.from((json['videoMetadata'] as Map?) ?? const {});
    final rawMetaPublished = metaMap['publishedAt'];
    final rawCreatedAt = json['createdAt'];

    final rawPlatformId = ((metaMap['platformId'] as String?) ?? '').trim();

    return SummaryResult(
      videoMetadata: VideoMetadata(
        videoId: (metaMap['videoId'] as String?) ?? '',
        title: (metaMap['title'] as String?) ?? '',
        channelName: (metaMap['channelName'] as String?) ?? '',
        thumbnailUrl: (metaMap['thumbnailUrl'] as String?) ?? '',
        platformId: rawPlatformId.isEmpty ? 'youtube' : rawPlatformId,
        sourceUrl: ((metaMap['sourceUrl'] as String?) ?? '').trim(),
        totalCommentCount: (metaMap['totalCommentCount'] as num?)?.toInt(),
        publishedAt: rawMetaPublished is String
            ? DateTime.tryParse(rawMetaPublished)
            : null,
      ),
      analyzedCommentCount:
          (json['analyzedCommentCount'] as num?)?.toInt() ?? 0,
      filteredSpamCount: (json['filteredSpamCount'] as num?)?.toInt() ?? 0,
      provider: AiProviderType.fromStorage(json['provider'] as String?),
      modelName: (json['modelName'] as String?) ?? '',
      createdAt: rawCreatedAt is String
          ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
          : DateTime.now(),
      payload: AiSummaryPayload.fromJson(
        Map<String, dynamic>.from((json['payload'] as Map?) ?? const {}),
      ),
    );
  }
}
