import 'dart:convert';

import '../../core/errors/app_exception.dart';
import '../../data/models/summary_result.dart';

/// Parses and validates raw LLM JSON output into a strongly typed [AiSummaryPayload],
/// normalizing Layer 1 polarity percentages so they always sum to exactly 100.
class SummaryJsonParser {
  const SummaryJsonParser();

  static final RegExp _markdownFenceRegex = RegExp(
    r'^```(?:json)?\s*([\s\S]*?)\s*```$',
    caseSensitive: false,
  );

  AiSummaryPayload parse(String rawResponse) {
    final cleaned = _stripCodeFences(rawResponse.trim());
    if (cleaned.isEmpty) {
      throw const InvalidAiResponseException();
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } on FormatException {
      throw const InvalidAiResponseException();
    }

    if (decoded is! Map) {
      throw const InvalidAiResponseException();
    }

    final map = Map<String, dynamic>.from(decoded);
    final tldr = _readRequiredText(map['tldr']);
    final vibe = _readRequiredText(map['vibe']);

    final rawSentiment = map['sentiment'];
    if (rawSentiment is! Map) {
      throw const InvalidAiResponseException();
    }
    final sentiment = _parseAndNormalizeSentiment(
      Map<String, dynamic>.from(rawSentiment),
    );

    final rawNuance = map['nuance'];
    final nuanceMap = rawNuance is Map
        ? Map<String, dynamic>.from(rawNuance)
        : const <String, dynamic>{};
    final nuance = SentimentNuance(
      bercanda: _parsePercent(nuanceMap['bercanda']),
      sarkas: _parsePercent(nuanceMap['sarkas']),
      kritikSaran: _parsePercent(nuanceMap['kritik_saran']),
      tanyaInfo: _parsePercent(nuanceMap['tanya_info']),
    );

    return AiSummaryPayload(
      tldr: tldr,
      vibe: vibe,
      sentiment: sentiment,
      nuance: nuance,
      pro: _parseStringList(map['pro']),
      kontra: _parseStringList(map['kontra']),
      topik: _parseTopics(map['topik']),
      highlight: _parseHighlights(map['highlight']),
    );
  }

  String _stripCodeFences(String input) {
    final match = _markdownFenceRegex.firstMatch(input);
    if (match != null) {
      return (match.group(1) ?? '').trim();
    }
    return input;
  }

  String _readRequiredText(dynamic value) {
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    throw const InvalidAiResponseException();
  }

  SentimentPolarity _parseAndNormalizeSentiment(Map<String, dynamic> map) {
    var positif = _parseNonNegativeInt(map['positif']);
    var netral = _parseNonNegativeInt(map['netral']);
    var negatif = _parseNonNegativeInt(map['negatif']);

    final total = positif + netral + negatif;
    if (total <= 0) {
      throw const InvalidAiResponseException();
    }

    if (total == 100) {
      return SentimentPolarity(
        positif: positif,
        netral: netral,
        negatif: negatif,
      );
    }

    final values = [positif, netral, negatif];

    // Small 1-2% drift: adjust the largest bucket directly to keep minor buckets intact.
    if ((total - 100).abs() <= 2) {
      final maxIndex = _indexOfMax(values);
      values[maxIndex] = (values[maxIndex] + (100 - total)).clamp(0, 100);
    } else {
      // Larger drift: scale proportionally and assign rounding remainder to the largest bucket.
      for (var i = 0; i < values.length; i++) {
        values[i] = ((values[i] * 100) / total).round();
      }
      final diff = 100 - (values[0] + values[1] + values[2]);
      if (diff != 0) {
        final maxIndex = _indexOfMax(values);
        values[maxIndex] = (values[maxIndex] + diff).clamp(0, 100);
      }
    }

    return SentimentPolarity(
      positif: values[0],
      netral: values[1],
      negatif: values[2],
    );
  }

  int _indexOfMax(List<int> values) {
    var maxIndex = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[maxIndex]) {
        maxIndex = i;
      }
    }
    return maxIndex;
  }

  int _parseNonNegativeInt(dynamic raw) {
    if (raw is int) return raw < 0 ? 0 : raw;
    if (raw is num) {
      final rounded = raw.round();
      return rounded < 0 ? 0 : rounded;
    }
    if (raw is String) {
      final cleaned = raw.trim().replaceAll('%', '');
      final parsed = num.tryParse(cleaned)?.round() ?? 0;
      return parsed < 0 ? 0 : parsed;
    }
    return 0;
  }

  int _parsePercent(dynamic raw) => _parseNonNegativeInt(raw).clamp(0, 100);

  List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return List.unmodifiable([
      for (final item in raw)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ]);
  }

  List<TopicItem> _parseTopics(dynamic raw) {
    if (raw is! List) return const [];
    final topics = <TopicItem>[];
    for (final item in raw) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final nama = ((map['nama'] as String?) ?? '').trim();
        if (nama.isNotEmpty) {
          topics.add(
            TopicItem(nama: nama, persen: _parsePercent(map['persen'])),
          );
        }
      }
    }
    return List.unmodifiable(topics);
  }

  List<HighlightComment> _parseHighlights(dynamic raw) {
    if (raw is! List) return const [];
    final highlights = <HighlightComment>[];
    for (final item in raw) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final teks = ((map['teks'] as String?) ?? '').trim();
        if (teks.isNotEmpty) {
          highlights.add(
            HighlightComment(
              teks: teks,
              polaritas: _normalizePolarityLabel(map['polaritas']),
              nuansa: ((map['nuansa'] as String?) ?? '').trim(),
              likes: _parseNonNegativeInt(map['likes']),
            ),
          );
        }
      }
    }
    return List.unmodifiable(highlights);
  }

  String _normalizePolarityLabel(dynamic raw) {
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      if (lower.contains('pos')) return 'Positif';
      if (lower.contains('neg')) return 'Negatif';
    }
    return 'Netral';
  }
}
