import '../../data/models/summary_result.dart';

/// Formats a [SummaryResult] into clean, share-ready plain text for the clipboard.
abstract final class SummaryCopyFormatter {
  static String format(SummaryResult result) {
    final buffer = StringBuffer();
    final meta = result.videoMetadata;
    final sentiment = result.sentiment;
    final nuance = result.nuance;

    buffer.writeln(meta.title.isEmpty ? 'Hasil Rangkuman Comenly' : meta.title);
    if (meta.channelName.isNotEmpty) {
      buffer.writeln('Channel: ${meta.channelName}');
    }
    buffer.writeln(
      '${result.analyzedCommentCount} komentar dianalisis · ${result.filteredSpamCount} spam difilter',
    );
    buffer.writeln();

    buffer.writeln('RINGKASAN');
    buffer.writeln(result.tldr);
    buffer.writeln('Vibe: ${result.vibe}');
    buffer.writeln();

    buffer.writeln('SENTIMEN & NUANSA');
    buffer.writeln(
      'Polaritas: Positif ${sentiment.positif}% · Netral ${sentiment.netral}% · Negatif ${sentiment.negatif}%',
    );
    buffer.writeln(
      'Nuansa: Bercanda ${nuance.bercanda}% · Kritik/Saran ${nuance.kritikSaran}% · Tanya/Info ${nuance.tanyaInfo}% · Sarkas ${nuance.sarkas}%',
    );

    if (result.pro.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('PRO (YANG DISUKAI)');
      for (final item in result.pro) {
        buffer.writeln('- $item');
      }
    }

    if (result.kontra.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('KONTRA (YANG DIKRITIK)');
      for (final item in result.kontra) {
        buffer.writeln('- $item');
      }
    }

    if (result.topik.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('TOPIK UTAMA');
      for (final topic in result.topik) {
        buffer.writeln('- ${topic.nama} (${topic.persen}%)');
      }
    }

    if (result.highlight.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('HIGHLIGHT KOMENTAR');
      for (final item in result.highlight) {
        final label = item.nuansa.isEmpty
            ? item.polaritas
            : '${item.polaritas} · ${item.nuansa}';
        buffer.writeln('- "${item.teks}" ($label · ${item.likes} likes)');
      }
    }

    return buffer.toString().trim();
  }
}
