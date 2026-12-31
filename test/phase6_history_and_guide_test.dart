import 'package:comenly/core/theme/theme_mode_provider.dart';
import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/data/models/summary_result.dart';
import 'package:comenly/data/models/video_metadata.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:comenly/presentation/screens/history_screen.dart';
import 'package:comenly/presentation/screens/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

SummaryResult _sampleHistoryItem({
  required String videoId,
  required String title,
  required String channel,
  required int positif,
  required int netral,
  required int negatif,
}) {
  return SummaryResult(
    videoMetadata: VideoMetadata(
      videoId: videoId,
      title: title,
      channelName: channel,
      thumbnailUrl: '',
    ),
    analyzedCommentCount: 120,
    filteredSpamCount: 10,
    provider: AiProviderType.gemini,
    modelName: 'gemini-3.5-flash-lite',
    createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    payload: AiSummaryPayload(
      tldr: 'Inti diskusi untuk $title.',
      vibe: 'Ramai dan interaktif.',
      sentiment: SentimentPolarity(
        positif: positif,
        netral: netral,
        negatif: negatif,
      ),
      nuance: const SentimentNuance(
        bercanda: 35,
        sarkas: 10,
        kritikSaran: 25,
        tanyaInfo: 20,
      ),
      pro: const ['Informatif'],
      kontra: const ['Durasi terlalu panjang'],
      topik: const [TopicItem(nama: 'Pembahasan utama', persen: 60)],
      highlight: const [
        HighlightComment(
          teks: 'Sangat membantu!',
          polaritas: 'Positif',
          nuansa: 'Apresiasi',
          likes: 44,
        ),
      ],
    ),
  );
}

Future<void> _pumpWithHistory(
  WidgetTester tester,
  InMemoryHistoryRepository repo,
) async {
  SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1100, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        historyRepositoryProvider.overrideWithValue(repo),
      ],
      child: const ComenlyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Phase 6 — Persistent History, Search/Filter & Guide Screen', () {
    testWidgets(
      'searches, filters by sentiment, opens offline result, and deletes per item in HistoryScreen',
      (tester) async {
        final repo = InMemoryHistoryRepository([
          _sampleHistoryItem(
            videoId: 'vid_pos_001',
            title: 'Tutorial Flutter Desktop',
            channel: 'Dev Santai',
            positif: 70,
            netral: 20,
            negatif: 10,
          ),
          _sampleHistoryItem(
            videoId: 'vid_neg_002',
            title: 'Review Update Bermasalah',
            channel: 'Gadget Kritik',
            positif: 15,
            netral: 20,
            negatif: 65,
          ),
        ]);

        await _pumpWithHistory(tester, repo);

        // Open History tab.
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();

        final inHistory = find.byType(HistoryScreen);
        Finder historyText(String text) =>
            find.descendant(of: inHistory, matching: find.text(text));

        expect(historyText('Tutorial Flutter Desktop'), findsOneWidget);
        expect(historyText('Review Update Bermasalah'), findsOneWidget);

        // Filter by Negatif.
        await tester.tap(find.byKey(const Key('filter_negatif')));
        await tester.pumpAndSettle();
        expect(historyText('Tutorial Flutter Desktop'), findsNothing);
        expect(historyText('Review Update Bermasalah'), findsOneWidget);

        // Reset filter to Semua and search by channel name.
        await tester.tap(find.byKey(const Key('filter_semua')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('history_search_field')),
          'Dev Santai',
        );
        await tester.pumpAndSettle();
        expect(historyText('Tutorial Flutter Desktop'), findsOneWidget);
        expect(historyText('Review Update Bermasalah'), findsNothing);

        // Tap item to open ResultScreen offline.
        await tester.tap(historyText('Tutorial Flutter Desktop'));
        await tester.pumpAndSettle();
        expect(find.text('Hasil Rangkuman'), findsOneWidget);
        expect(
          find.text('Inti diskusi untuk Tutorial Flutter Desktop.'),
          findsOneWidget,
        );

        // Go back, clear search, and delete one item.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('history_search_field')), '');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('delete_history_vid_pos_001')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(historyText('Tutorial Flutter Desktop'), findsNothing);
        expect(historyText('Review Update Bermasalah'), findsOneWidget);
        expect(await repo.getAll(), hasLength(1));
      },
    );

    testWidgets('Settings "Hapus semua riwayat lokal" clears persisted history', (
      tester,
    ) async {
      final repo = InMemoryHistoryRepository([
        _sampleHistoryItem(
          videoId: 'vid_pos_001',
          title: 'Video Uji Hapus Semua',
          channel: 'Dev ID',
          positif: 75,
          netral: 15,
          negatif: 10,
        ),
      ]);

      await _pumpWithHistory(tester, repo);

      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();

      final settingsScrollable = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      final platformHeader = find.byKey(
        const Key('platform_data_collapsible_header'),
      );
      await tester.scrollUntilVisible(
        platformHeader,
        250,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(platformHeader);
      await tester.tap(platformHeader);
      await tester.pumpAndSettle();

      final clearTile = find.byKey(const Key('clear_history_tile'));
      await tester.scrollUntilVisible(
        clearTile,
        250,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(clearTile);
      await tester.pumpAndSettle();
      await tester.tap(clearTile);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(await repo.getAll(), isEmpty);
      expect(find.text('Semua riwayat lokal telah dihapus.'), findsOneWidget);
    });

    testWidgets('GuideScreen displays collapsed cards, expands on tap, and replays Onboarding', (
      tester,
    ) async {
      await _pumpWithHistory(tester, InMemoryHistoryRepository());

      await tester.tap(find.text('Panduan'));
      await tester.pumpAndSettle();

      // All 3 guide cards are visible and collapsed initially (Option 1).
      expect(find.text('Cara membuat API Key gratis'), findsOneWidget);
      expect(find.text('Arti Sentimen 2 Lapisan'), findsOneWidget);
      expect(find.text('Privasi & Penyimpanan Lokal'), findsOneWidget);
      expect(find.text('Buka Setelan API Key'), findsNothing);

      // Tap first card to expand and reveal details.
      await tester.tap(find.byKey(const Key('guide_api_key_header')));
      await tester.pumpAndSettle();
      expect(find.text('Buka Setelan API Key'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('guide_replay_onboarding_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('guide_replay_onboarding_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_replay_onboarding_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Baca intinya saja,\nbukan ribuan komentar.'),
        findsOneWidget,
      );
    });
  });
}
