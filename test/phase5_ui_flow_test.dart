import 'dart:async';

import 'package:comenly/core/errors/app_exception.dart';
import 'package:comenly/core/theme/theme_mode_provider.dart';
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
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  String get modelName => 'gemini-helium';

  @override
  Future<String> generateJson(LlmPrompt prompt, {CancelToken? cancelToken}) =>
      throw UnimplementedError();
}

class _FakeOrchestrator extends SummarizerOrchestrator {
  _FakeOrchestrator({
    required this.onSummarize,
  }) : super(sourceAdapter: _StubAdapter(), llmProvider: _StubLlm());

  final Future<SummaryResult> Function({
    required String url,
    required int commentLimit,
    CancelToken? cancelToken,
    void Function(SummarizationProgress progress)? onProgress,
  }) onSummarize;

  @override
  Future<SummaryResult> summarize({
    required String url,
    int commentLimit = 200,
    CancelToken? cancelToken,
    void Function(SummarizationProgress progress)? onProgress,
  }) {
    return onSummarize(
      url: url,
      commentLimit: commentLimit,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
  }
}

SummaryResult _sampleResult({String title = 'Belajar Flutter di RAM 8GB'}) {
  return SummaryResult(
    videoMetadata: VideoMetadata(
      videoId: 'dQw4w9WgXcQ',
      title: title,
      channelName: 'Dev Indonesia',
      thumbnailUrl: '',
    ),
    analyzedCommentCount: 182,
    filteredSpamCount: 18,
    provider: AiProviderType.gemini,
    modelName: 'gemini-helium',
    createdAt: DateTime.utc(2026, 6, 1),
    payload: const AiSummaryPayload(
      tldr: 'Mayoritas penonton sangat terbantu dengan tips tanpa emulator.',
      vibe: 'Santai, suportif, dan penuh candaan.',
      sentiment: SentimentPolarity(positif: 60, netral: 25, negatif: 15),
      nuance: SentimentNuance(
        bercanda: 40,
        sarkas: 12,
        kritikSaran: 28,
        tanyaInfo: 20,
      ),
      pro: ['Penjelasan runtut', 'Ramah laptop spek rendah'],
      kontra: ['Volume audio sedikit turun di menit 10'],
      topik: [
        TopicItem(nama: 'Performa RAM 8GB', persen: 45),
        TopicItem(nama: 'Kualitas audio', persen: 24),
      ],
      highlight: [
        HighlightComment(
          teks: 'Laptop RAM 8GB akhirnya bisa bernapas lega haha',
          polaritas: 'Positif',
          nuansa: 'Bercanda',
          likes: 142,
        ),
      ],
    ),
  );
}

Future<void> _pumpConfiguredApp(
  WidgetTester tester, {
  required Size size,
  SummarizerOrchestratorFactory? orchestratorFactory,
}) async {
  SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
  FlutterSecureStorage.setMockInitialValues({
    'youtube_api_key': 'yt-valid-key',
    'ai_provider': 'gemini',
    'ai_api_key': 'gem-valid-key',
    'ai_model': 'gemini-helium',
  });
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        historyRepositoryProvider.overrideWithValue(InMemoryHistoryRepository()),
        if (orchestratorFactory != null)
          summarizerOrchestratorFactoryProvider
              .overrideWithValue(orchestratorFactory),
      ],
      child: const ComenlyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Phase 5 — Model Dropdown, Home Flow, Loading & Result Screen', () {
    testWidgets('Settings model dropdown updates when switching provider and persists choice', (
      tester,
    ) async {
      await _pumpConfiguredApp(tester, size: const Size(1100, 900));

      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();

      // BYOK starts collapsed when keys are already configured, with status pill visible.
      expect(find.text('BYOK aktif'), findsOneWidget);
      expect(find.byKey(const Key('ai_provider_dropdown')), findsNothing);

      // Expand BYOK card.
      await tester.tap(find.byKey(const Key('byok_collapsible_header')));
      await tester.pumpAndSettle();

      // Switch provider Gemini -> Groq; model dropdown updates automatically.
      await tester.tap(find.byKey(const Key('ai_provider_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Groq').last);
      await tester.pumpAndSettle();

      expect(find.text('Llama 3.3 70B Versatile (Default)'), findsOneWidget);

      // Select Llama 3.1 8B Instant and save.
      await tester.tap(find.byKey(const Key('ai_model_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Llama 3.1 8B Instant').last);
      await tester.pumpAndSettle();

      final saveButton = find.byKey(const Key('save_byok_button'));
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      const storage = FlutterSecureStorage();
      expect(await storage.read(key: 'ai_provider'), 'groq');
      expect(await storage.read(key: 'ai_model'), 'llama-3.1-8b-instant');
    });

    testWidgets(
      'runs full Home -> 4-stage Loading -> Result flow, switches tabs, copies text, and updates Recent History',
      (tester) async {
        String? copiedClipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedClipboardText = args['text'] as String?;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final completer = Completer<SummaryResult>();
        int? capturedLimit;

        await _pumpConfiguredApp(
          tester,
          size: const Size(1100, 900),
          orchestratorFactory: (_) => _FakeOrchestrator(
            onSummarize: ({
              required url,
              required commentLimit,
              cancelToken,
              onProgress,
            }) async {
              capturedLimit = commentLimit;
              onProgress?.call(
                SummarizationProgress.fromStage(
                  SummarizationStage.preprocessing,
                ),
              );
              return completer.future;
            },
          ),
        );

        await tester.enterText(
          find.byKey(const Key('youtube_url_field')),
          'https://youtu.be/dQw4w9WgXcQ',
        );
        await tester.tap(find.text('300'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('home_summarize_button')));
        await tester.pump();

        // Loading 4 stages card is visible.
        expect(find.text('Sedang merangkum komentar...'), findsOneWidget);
        expect(find.byKey(const Key('cancel_summarize_button')), findsOneWidget);
        expect(capturedLimit, 300);

        // Complete summarization -> navigates to ResultScreen.
        completer.complete(_sampleResult());
        await tester.pumpAndSettle();

        expect(find.text('Hasil Rangkuman'), findsOneWidget);
        expect(find.text('Belajar Flutter di RAM 8GB'), findsOneWidget);
        expect(find.text('Positif 60%'), findsOneWidget);
        expect(find.text('Bercanda 40%'), findsOneWidget);

        // Desktop width shows Pro & Kontra side by side (2 columns).
        expect(find.byKey(const Key('pro_kontra_two_column')), findsOneWidget);
        expect(find.text('Penjelasan runtut'), findsOneWidget);
        expect(find.text('Volume audio sedikit turun di menit 10'), findsOneWidget);

        // Switch to Topik tab.
        await tester.tap(find.text('Topik'));
        await tester.pumpAndSettle();
        expect(find.text('Performa RAM 8GB'), findsOneWidget);
        expect(find.text('45%'), findsOneWidget);

        // Switch to Highlight tab.
        await tester.tap(find.text('Highlight'));
        await tester.pumpAndSettle();
        expect(
          find.text('"Laptop RAM 8GB akhirnya bisa bernapas lega haha"'),
          findsOneWidget,
        );
        expect(find.text('Positif · Bercanda · 142 likes'), findsOneWidget);

        // Copy summary to clipboard.
        await tester.tap(find.byKey(const Key('copy_summary_button')));
        await tester.pumpAndSettle();
        expect(copiedClipboardText, contains('Belajar Flutter di RAM 8GB'));
        expect(copiedClipboardText, contains('Positif 60%'));

        // Navigate back to Home -> item appears in Riwayat terakhir (and desktop sidebar).
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Belajar Flutter di RAM 8GB'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets('cancels active loading cleanly without showing an error card', (
      tester,
    ) async {
      CancelToken? capturedToken;

      await _pumpConfiguredApp(
        tester,
        size: const Size(1100, 800),
        orchestratorFactory: (_) => _FakeOrchestrator(
          onSummarize: ({
            required url,
            required commentLimit,
            cancelToken,
            onProgress,
          }) async {
            capturedToken = cancelToken;
            final completer = Completer<SummaryResult>();
            cancelToken?.whenCancel.then((_) {
              if (!completer.isCompleted) {
                completer.completeError(const RequestCancelledException());
              }
            });
            return completer.future;
          },
        ),
      );

      await tester.enterText(
        find.byKey(const Key('youtube_url_field')),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.tap(find.byKey(const Key('home_summarize_button')));
      await tester.pump();

      expect(find.text('Sedang merangkum komentar...'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cancel_summarize_button')));
      await tester.pumpAndSettle();

      expect(capturedToken?.isCancelled, isTrue);
      expect(find.text('Sedang merangkum komentar...'), findsNothing);
      expect(find.byKey(const Key('home_summarize_button')), findsOneWidget);
    });

    testWidgets('shows calm error cards with contextual recovery actions', (
      tester,
    ) async {
      await _pumpConfiguredApp(
        tester,
        size: const Size(420, 800),
        orchestratorFactory: (_) => _FakeOrchestrator(
          onSummarize: ({
            required url,
            required commentLimit,
            cancelToken,
            onProgress,
          }) async {
            throw const QuotaExceededException();
          },
        ),
      );

      // 1. Invalid URL shows inline calm error without hitting orchestrator.
      await tester.enterText(
        find.byKey(const Key('youtube_url_field')),
        'https://example.com/not-youtube',
      );
      await tester.tap(find.byKey(const Key('home_summarize_button')));
      await tester.pumpAndSettle();
      expect(find.text('Link YouTube tidak valid'), findsOneWidget);

      // 2. Valid URL hitting QuotaExceededException shows "Buka Setelan ->".
      await tester.enterText(
        find.byKey(const Key('youtube_url_field')),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.tap(find.byKey(const Key('home_summarize_button')));
      await tester.pumpAndSettle();
      expect(find.text('Kuota API habis'), findsOneWidget);
      expect(find.byKey(const Key('error_open_settings_button')), findsOneWidget);
    });
  });
}
