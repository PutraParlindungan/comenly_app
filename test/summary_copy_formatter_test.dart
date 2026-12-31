import 'package:comenly/core/utils/summary_copy_formatter.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/data/models/summary_result.dart';
import 'package:comenly/data/models/video_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SummaryCopyFormatter formats all sections cleanly for clipboard sharing', () {
    final result = SummaryResult(
      videoMetadata: const VideoMetadata(
        videoId: 'dQw4w9WgXcQ',
        title: 'Belajar Flutter di RAM 8GB',
        channelName: 'Dev ID',
        thumbnailUrl: '',
      ),
      analyzedCommentCount: 185,
      filteredSpamCount: 15,
      provider: AiProviderType.gemini,
      modelName: 'gemini-helium',
      createdAt: DateTime.utc(2026, 6, 1),
      payload: const AiSummaryPayload(
        tldr: 'Penonton terbantu dengan tips Flutter tanpa emulator.',
        vibe: 'Santai, suportif, dan banyak candaan.',
        sentiment: SentimentPolarity(positif: 65, netral: 25, negatif: 10),
        nuance: SentimentNuance(
          bercanda: 40,
          sarkas: 10,
          kritikSaran: 28,
          tanyaInfo: 22,
        ),
        pro: ['Penjelasan runtut', 'Cocok untuk laptop spek rendah'],
        kontra: ['Volume audio sedikit pelan'],
        topik: [TopicItem(nama: 'Performa RAM 8GB', persen: 45)],
        highlight: [
          HighlightComment(
            teks: 'Akhirnya laptop 8GB bisa bernapas lega!',
            polaritas: 'Positif',
            nuansa: 'Bercanda',
            likes: 142,
          ),
        ],
      ),
    );

    final formatted = SummaryCopyFormatter.format(result);

    expect(formatted, contains('Belajar Flutter di RAM 8GB'));
    expect(formatted, contains('185 komentar dianalisis · 15 spam difilter'));
    expect(formatted, contains('Penonton terbantu dengan tips Flutter'));
    expect(formatted, contains('Positif 65% · Netral 25% · Negatif 10%'));
    expect(formatted, contains('Bercanda 40%'));
    expect(formatted, contains('- Penjelasan runtut'));
    expect(formatted, contains('- Volume audio sedikit pelan'));
    expect(formatted, contains('- Performa RAM 8GB (45%)'));
    expect(formatted, contains('142 likes'));
  });
}
