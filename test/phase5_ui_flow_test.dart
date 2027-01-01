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
import 'package:comenly/domain/services/connection_test_service.dart';
import 'package:comenly/domain/services/prompt_builder.dart';
import 'package:comenly/domain/services/summarizer_orchestrator.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/app_settings_providers.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:comenly/presentation/screens/settings_screen.dart';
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

class _FakeConnectionTestService extends ConnectionTestService {
  _FakeConnectionTestService(this.result);

  final ConnectionTestResult result;

  @override
  Future<ConnectionTestResult> testAll(
    ByokConfig config, {
    CancelToken? cancelToken,
  }) async {
    return result;
  }
}

Future<void> _pumpConfiguredApp(
  WidgetTester tester, {
  required Size size,
  SummarizerOrchestratorFactory? orchestratorFactory,
  InMemoryHistoryRepository? historyRepo,
  ConnectionTestService? connectionTestService,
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
        historyRepositoryProvider
            .overrideWithValue(historyRepo ?? InMemoryHistoryRepository()),
        if (orchestratorFactory != null)
          summarizerOrchestratorFactoryProvider
              .overrideWithValue(orchestratorFactory),
        if (connectionTestService != null)
          connectionTestServiceProvider
              .overrideWithValue(connectionTestService),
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

    testWidgets(
      'isolates Home errors from ResultScreen and refreshes ResultScreen locally using sourceUrl',
      (tester) async {
        final historyRepo = InMemoryHistoryRepository([
          _sampleResult(title: 'Video Tersimpan Lama'),
        ]);
        String? refreshedUrl;
        var shouldFailRefresh = false;

        await _pumpConfiguredApp(
          tester,
          size: const Size(1100, 900),
          historyRepo: historyRepo,
          orchestratorFactory: (_) => _FakeOrchestrator(
            onSummarize: ({
              required url,
              required commentLimit,
              cancelToken,
              onProgress,
            }) async {
              refreshedUrl = url;
              if (shouldFailRefresh) {
                throw const OfflineException();
              }
              return _sampleResult(title: 'Video Tersimpan Diperbarui');
            },
          ),
        );

        // Trigger an invalid-URL error on Home.
        await tester.enterText(
          find.byKey(const Key('youtube_url_field')),
          'https://example.com/bad-url',
        );
        await tester.tap(find.byKey(const Key('home_summarize_button')));
        await tester.pumpAndSettle();
        expect(find.text('Link YouTube tidak valid'), findsOneWidget);

        // Open saved history item -> Home error must NOT leak into ResultScreen.
        await tester.tap(find.byKey(const Key('sidebar_recent_dQw4w9WgXcQ')));
        await tester.pumpAndSettle();
        expect(find.text('Hasil Rangkuman'), findsOneWidget);
        expect(find.text('Link YouTube tidak valid'), findsNothing);

        // Refresh succeeds and updates result locally.
        await tester.tap(find.byKey(const Key('refresh_summary_button')));
        await tester.pumpAndSettle();
        expect(refreshedUrl, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
        expect(find.text('Video Tersimpan Diperbarui'), findsOneWidget);

        // Failing refresh shows calm error locally without leaking back to Home.
        shouldFailRefresh = true;
        await tester.tap(find.byKey(const Key('refresh_summary_button')));
        await tester.pumpAndSettle();
        expect(find.text('Perangkat sedang offline'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Perangkat sedang offline'), findsNothing);
      },
    );

    testWidgets(
      'Paste Clipboard button populates URL field and handles empty clipboard cleanly',
      (tester) async {
        String? clipboardText = '';
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': clipboardText};
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await _pumpConfiguredApp(tester, size: const Size(1100, 800));

        // Empty clipboard shows friendly SnackBar.
        await tester.tap(find.byKey(const Key('paste_url_button')));
        await tester.pumpAndSettle();
        expect(find.text('Clipboard masih kosong.'), findsOneWidget);

        // Non-empty clipboard populates URL field.
        clipboardText = 'https://youtu.be/dQw4w9WgXcQ';
        await tester.tap(find.byKey(const Key('paste_url_button')));
        await tester.pumpAndSettle();
        final field = tester.widget<TextField>(
          find.byKey(const Key('youtube_url_field')),
        );
        expect(field.controller?.text, 'https://youtu.be/dQw4w9WgXcQ');
      },
    );

    testWidgets(
      'SettingsScreen runs Tes Koneksi and clears stored API keys after confirmation',
      (tester) async {
        await _pumpConfiguredApp(
          tester,
          size: const Size(1100, 900),
          connectionTestService: _FakeConnectionTestService(
            const ConnectionTestResult(
              youtube: ServiceCheckResult(
                serviceName: 'YouTube',
                isValid: true,
                message: 'Koneksi YouTube valid.',
              ),
              ai: ServiceCheckResult(
                serviceName: 'Gemini',
                isValid: false,
                message: 'API Key Gemini ditolak atau belum aktif (401).',
              ),
            ),
          ),
        );

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();

        // Expand BYOK card.
        await tester.tap(find.byKey(const Key('byok_collapsible_header')));
        await tester.pumpAndSettle();

        final settingsScroll = find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;

        final testBtn = find.byKey(const Key('test_connection_button'));
        await tester.scrollUntilVisible(
          testBtn,
          200,
          scrollable: settingsScroll,
        );
        await tester.ensureVisible(testBtn);
        await tester.pumpAndSettle();
        await tester.tap(testBtn);
        await tester.pumpAndSettle();

        expect(find.text('Koneksi YouTube valid.'), findsOneWidget);
        expect(
          find.text('API Key Gemini ditolak atau belum aktif (401).'),
          findsOneWidget,
        );

        // Clear all stored keys via confirmation dialog.
        await tester.ensureVisible(find.text('Hapus Key'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus Key'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        const storage = FlutterSecureStorage();
        expect(await storage.read(key: 'youtube_api_key'), isNull);
        expect(await storage.read(key: 'ai_api_key'), isNull);
        expect(find.text('Belum ada key'), findsOneWidget);
      },
    );
  });
}
