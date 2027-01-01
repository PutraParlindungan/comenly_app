import 'dart:io';

import 'package:comenly/core/utils/relative_time_formatter.dart';
import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/data/models/summary_result.dart';
import 'package:comenly/data/models/video_metadata.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SummaryResult _makeSummary({
  required String videoId,
  required String title,
  required DateTime createdAt,
  int positif = 60,
  int netral = 25,
  int negatif = 15,
}) {
  return SummaryResult(
    videoMetadata: VideoMetadata(
      videoId: videoId,
      title: title,
      channelName: 'Channel $videoId',
      thumbnailUrl: '',
    ),
    analyzedCommentCount: 150,
    filteredSpamCount: 12,
    provider: AiProviderType.gemini,
    modelName: 'gemini-3.5-flash-lite',
    createdAt: createdAt,
    payload: AiSummaryPayload(
      tldr: 'Ringkasan untuk $title.',
      vibe: 'Santai dan suportif.',
      sentiment: SentimentPolarity(
        positif: positif,
        netral: netral,
        negatif: negatif,
      ),
      nuance: const SentimentNuance(
        bercanda: 30,
        sarkas: 10,
        kritikSaran: 25,
        tanyaInfo: 15,
      ),
      pro: const ['Penjelasan jelas'],
      kontra: const ['Audio agak pelan'],
      topik: const [TopicItem(nama: 'Materi inti', persen: 55)],
      highlight: const [
        HighlightComment(
          teks: 'Keren banget bang!',
          polaritas: 'Positif',
          nuansa: 'Apresiasi',
          likes: 99,
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('HistoryDatabase (SQLite FFI)', () {
    late HistoryDatabase db;

    setUp(() {
      db = HistoryDatabase(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('upserts summaries, returns newest first, and replaces duplicates by videoId', () async {
      final older = _makeSummary(
        videoId: 'vid_old_0001',
        title: 'Video Lama',
        createdAt: DateTime.utc(2026, 6, 1, 10, 0),
      );
      final newer = _makeSummary(
        videoId: 'vid_new_0002',
        title: 'Video Baru',
        createdAt: DateTime.utc(2026, 6, 2, 12, 0),
      );

      await db.upsert(older);
      await db.upsert(newer);

      var list = await db.getAll();
      expect(list.map((e) => e.videoMetadata.videoId), [
        'vid_new_0002',
        'vid_old_0001',
      ]);

      // Refreshing older video updates its content and moves it to the top.
      final refreshedOld = _makeSummary(
        videoId: 'vid_old_0001',
        title: 'Video Lama (Diperbarui)',
        createdAt: DateTime.utc(2026, 6, 3, 8, 0),
      );
      await db.upsert(refreshedOld);

      list = await db.getAll();
      expect(list, hasLength(2));
      expect(list.first.videoMetadata.videoId, 'vid_old_0001');
      expect(list.first.videoMetadata.title, 'Video Lama (Diperbarui)');
    });

    test('deletes a single summary and clears all rows cleanly', () async {
      await db.upsert(
        _makeSummary(
          videoId: 'vid_a_000001',
          title: 'Video A',
          createdAt: DateTime.utc(2026, 6, 1),
        ),
      );
      await db.upsert(
        _makeSummary(
          videoId: 'vid_b_000002',
          title: 'Video B',
          createdAt: DateTime.utc(2026, 6, 2),
        ),
      );

      await db.deleteByVideoId('vid_a_000001');
      var list = await db.getAll();
      expect(list.map((e) => e.videoMetadata.videoId), ['vid_b_000002']);

      await db.clearAll();
      list = await db.getAll();
      expect(list, isEmpty);
    });

    test('skips corrupted JSON rows (FormatException and TypeError) without failing getAll()', () async {
      final tempDir = await Directory.systemTemp.createTemp('comenly_db_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final dbPath = p.join(tempDir.path, 'corrupt_test.db');
      final testDb = HistoryDatabase(
        factory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      addTearDown(testDb.close);

      // Concurrent initial open/write operations must share the same opening future cleanly.
      await Future.wait([
        testDb.upsert(
          _makeSummary(
            videoId: 'vid_valid_01',
            title: 'Video Valid',
            createdAt: DateTime.utc(2026, 6, 3),
          ),
        ),
        testDb.getAll(),
      ]);

      final rawDb = await databaseFactoryFfi.openDatabase(dbPath);
      await rawDb.insert('summaries', {
        'video_id': 'vid_bad_json',
        'title': 'Bad JSON',
        'channel_name': 'X',
        'dominant_sentiment': 'Netral',
        'created_at': DateTime.utc(2026, 6, 2).millisecondsSinceEpoch,
        'result_json': '{not valid json',
      });
      await rawDb.insert('summaries', {
        'video_id': 'vid_bad_type',
        'title': 'Bad Type',
        'channel_name': 'Y',
        'dominant_sentiment': 'Netral',
        'created_at': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
        'result_json': '{"videoMetadata": 123, "payload": "corrupt"}',
      });
      await rawDb.close();

      final list = await testDb.getAll();
      expect(list, hasLength(1));
      expect(list.first.videoMetadata.videoId, 'vid_valid_01');
    });
  });

  group('RelativeTimeFormatter', () {
    test('formats Indonesian relative intervals accurately', () {
      final now = DateTime(2026, 6, 20, 12, 0);

      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(seconds: 20)),
          now: now,
        ),
        'Baru saja',
      );
      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(minutes: 15)),
          now: now,
        ),
        '15 mnt lalu',
      );
      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(hours: 3)),
          now: now,
        ),
        '3 jam lalu',
      );
      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(days: 1)),
          now: now,
        ),
        'Kemarin',
      );
      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(days: 4)),
          now: now,
        ),
        '4 hr lalu',
      );
      expect(
        RelativeTimeFormatter.format(
          now.subtract(const Duration(days: 14)),
          now: now,
        ),
        '2 mgg lalu',
      );
      expect(
        RelativeTimeFormatter.format(
          DateTime(2026, 1, 12, 9, 0),
          now: now,
        ),
        '12 Jan 2026',
      );
    });
  });
}
