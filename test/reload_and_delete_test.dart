import 'dart:async';

import 'package:comenly/data/adapters/comment_source_adapter.dart';
import 'package:comenly/data/llm/llm_provider.dart';
import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/data/models/comment_item.dart';
import 'package:comenly/data/models/summary_result.dart';
import 'package:comenly/data/models/video_metadata.dart';
import 'package:comenly/domain/services/prompt_builder.dart';
import 'package:comenly/domain/services/summarizer_orchestrator.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAdapter implements CommentSourceAdapter {
  @override
  String get platformId => 'youtube';

  @override
  String get platformName => 'YouTube';

  @override
  bool canHandle(String input) => true;

  @override
  Future<VideoMetadata> fetchMetadata(String input, {CancelToken? cancelToken}) =>
      throw UnimplementedError();

  @override
  Future<List<CommentItem>> fetchComments(
    String input, {
    int limit = 200,
    CancelToken? cancelToken,
  }) =>
      throw UnimplementedError();
}

class _StubLlm implements LlmProvider {
  @override
  AiProviderType get providerType => AiProviderType.gemini;

  @override
  String get modelName => 'gemini-3.5-flash-lite';

  @override
  Future<String> generateJson(LlmPrompt prompt, {CancelToken? cancelToken}) =>
      throw UnimplementedError();
}

class _BlockingOrchestrator extends SummarizerOrchestrator {
  _BlockingOrchestrator({required this.onStart})
      : super(sourceAdapter: _StubAdapter(), llmProvider: _StubLlm());

  final Future<SummaryResult> Function(CancelToken? cancelToken) onStart;

  @override
  Future<SummaryResult> summarize({
    required String url,
    int commentLimit = 200,
    CancelToken? cancelToken,
    void Function(SummarizationProgress progress)? onProgress,
  }) {
    return onStart(cancelToken);
  }
}

SummaryResult _sampleItem(String videoId, String title) {
  return SummaryResult(
    videoMetadata: VideoMetadata(
      videoId: videoId,
      title: title,
      channelName: 'Dev ID',
      thumbnailUrl: '',
    ),
    analyzedCommentCount: 100,
    filteredSpamCount: 5,
    provider: AiProviderType.gemini,
    modelName: 'gemini-3.5-flash-lite',
    createdAt: DateTime.now(),
    payload: const AiSummaryPayload(
      tldr: 'Ringkasan singkat.',
      vibe: 'Positif.',
      sentiment: SentimentPolarity(positif: 70, netral: 20, negatif: 10),
      nuance: SentimentNuance(
        bercanda: 20,
        sarkas: 5,
        kritikSaran: 15,
        tanyaInfo: 10,
      ),
      pro: ['Bagus'],
      kontra: ['Kurang panjang'],
      topik: [TopicItem(nama: 'Umum', persen: 60)],
      highlight: [],
    ),
  );
}

Future<SharedPreferences> _pumpRoot(
  WidgetTester tester, {
  required Size size,
  required InMemoryHistoryRepository repo,
  SummarizerOrchestratorFactory? orchestratorFactory,
}) async {
  SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  FlutterSecureStorage.setMockInitialValues({
    'youtube_api_key': 'yt-key',
    'ai_provider': 'gemini',
    'ai_api_key': 'gem-key',
    'ai_model': 'gemini-3.5-flash-lite',
  });
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ComenlyAppRoot(
      prefs: prefs,
      extraOverrides: [
        historyRepositoryProvider.overrideWithValue(repo),
        if (orchestratorFactory != null)
          summarizerOrchestratorFactoryProvider
              .overrideWithValue(orchestratorFactory),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets(
    'deletes a summary from Home recent list after confirmation',
    (tester) async {
      final repo = InMemoryHistoryRepository([
        _sampleItem('vid_home_01', 'Video Beranda Satu'),
      ]);

      await _pumpRoot(tester, size: const Size(1100, 900), repo: repo);

      expect(find.text('Video Beranda Satu'), findsAtLeastNWidgets(1));

      await tester.tap(find.byKey(const Key('home_delete_history_vid_home_01')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Video Beranda Satu'), findsNothing);
      expect(await repo.getAll(), isEmpty);
    },
  );

  testWidgets(
    'deletes a summary from ResultScreen AppBar and pops back cleanly',
    (tester) async {
      final repo = InMemoryHistoryRepository([
        _sampleItem('vid_res_02', 'Video Hasil Dua'),
      ]);

      await _pumpRoot(tester, size: const Size(420, 800), repo: repo);

      await tester.scrollUntilVisible(
        find.text('Video Hasil Dua'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Video Hasil Dua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Video Hasil Dua'));
      await tester.pumpAndSettle();
      expect(find.text('Hasil Rangkuman'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete_summary_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hasil Rangkuman'), findsNothing);
      expect(find.text('Video Hasil Dua'), findsNothing);
      expect(await repo.getAll(), isEmpty);
    },
  );

  testWidgets(
    'app reload cancels an in-flight request without errors and keeps persisted history',
    (tester) async {
      final repo = InMemoryHistoryRepository([
        _sampleItem('vid_keep_03', 'Video Tetap Aman'),
      ]);
      CancelToken? activeToken;
      final hangingCompleter = Completer<SummaryResult>();

      await _pumpRoot(
        tester,
        size: const Size(1100, 900),
        repo: repo,
        orchestratorFactory: (_) => _BlockingOrchestrator(
          onStart: (token) {
            activeToken = token;
            return hangingCompleter.future;
          },
        ),
      );

      // Start a hanging summarize request.
      await tester.enterText(
        find.byKey(const Key('youtube_url_field')),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.tap(find.byKey(const Key('home_summarize_button')));
      await tester.pump();
      expect(find.text('Sedang merangkum komentar...'), findsOneWidget);

      // Press global app reload button while request is still in-flight.
      await tester.tap(find.byKey(const Key('app_reload_button')));
      await tester.pumpAndSettle();

      expect(activeToken?.isCancelled, isTrue);
      expect(find.text('Sedang merangkum komentar...'), findsNothing);
      expect(find.text('Video Tetap Aman'), findsAtLeastNWidgets(1));

      // Completing the stale future after reload must NOT throw or touch disposed state.
      hangingCompleter.complete(_sampleItem('vid_stale_99', 'Video Usang'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Video Usang'), findsNothing);
      expect(find.text('Video Tetap Aman'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets('mobile bottom navigation bar and reload button work cleanly on mobile and tablet widths', (
    tester,
  ) async {
    final repo = InMemoryHistoryRepository();
    await _pumpRoot(tester, size: const Size(360, 800), repo: repo);
    expect(find.byKey(const Key('app_reload_button')), findsOneWidget);
    expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);

    // All 4 destinations are immediately reachable in 1 tap via NavigationBar.
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Panduan'), findsOneWidget);
    expect(find.text('Setelan'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat'), findsWidgets);
    expect(find.byKey(const Key('app_reload_button')), findsOneWidget);

    tester.view.physicalSize = const Size(750, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_reload_button')), findsOneWidget);
  });

  testWidgets('desktop sidebar lists recent summaries and opens ResultScreen on tap', (
    tester,
  ) async {
    final repo = InMemoryHistoryRepository([
      _sampleItem('vid_side_01', 'Video Cepat Sidebar'),
    ]);
    await _pumpRoot(tester, size: const Size(1100, 800), repo: repo);

    expect(find.text('TERAKHIR'), findsOneWidget);
    final sidebarTile = find.byKey(const Key('sidebar_recent_vid_side_01'));
    expect(sidebarTile, findsOneWidget);

    await tester.tap(sidebarTile);
    await tester.pumpAndSettle();

    expect(find.text('Hasil Rangkuman'), findsOneWidget);
    expect(find.byKey(const Key('pro_kontra_two_column')), findsOneWidget);
  });

  testWidgets('desktop sidebar collapses smoothly to 68px and keeps reload accessible', (
    tester,
  ) async {
    final repo = InMemoryHistoryRepository();
    await _pumpRoot(tester, size: const Size(1100, 800), repo: repo);

    double sidebarWidth() =>
        tester.getSize(find.byKey(const Key('desktop_sidebar'))).width;

    expect(sidebarWidth(), 216);
    expect(find.text('Muat ulang'), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle_sidebar_button')));
    await tester.pumpAndSettle();

    expect(sidebarWidth(), 68);
    expect(find.text('Muat ulang'), findsNothing);
    expect(find.byKey(const Key('app_reload_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle_sidebar_button')));
    await tester.pumpAndSettle();

    expect(sidebarWidth(), 216);
    expect(find.text('Muat ulang'), findsOneWidget);
  });
}
