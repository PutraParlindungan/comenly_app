import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../data/adapters/comment_source_adapter.dart';
import '../../data/adapters/youtube_adapter.dart';
import '../../data/llm/gemini_provider.dart';
import '../../data/llm/groq_provider.dart';
import '../../data/llm/llm_provider.dart';
import '../../data/local/history_database.dart';
import '../../data/models/byok_config.dart';
import '../../data/models/summary_result.dart';
import '../../domain/services/summarizer_orchestrator.dart';
import 'app_settings_providers.dart';

typedef SummarizerOrchestratorFactory = SummarizerOrchestrator Function(
  ByokConfig config,
);

/// Registered source adapters used to validate supported URLs via [CommentSourceAdapter.canHandle].
/// Future platforms (e.g. Reddit, manual paste) register here without modifying notifier logic.
final commentSourceAdaptersProvider =
    Provider<List<CommentSourceAdapter>>((ref) {
  final dio = ref.watch(dioProvider);
  return [YouTubeAdapter(apiKey: '', dio: dio)];
});

/// Builds the live BYOK orchestrator; overridable in tests to inject fakes.
final summarizerOrchestratorFactoryProvider =
    Provider<SummarizerOrchestratorFactory>((ref) {
  final dio = ref.watch(dioProvider);
  return (ByokConfig config) {
    final adapter = YouTubeAdapter(apiKey: config.youtubeApiKey, dio: dio);
    final LlmProvider llmProvider = switch (config.aiProvider) {
      AiProviderType.gemini => GeminiProvider(
          apiKey: config.aiApiKey,
          model: config.effectiveAiModel,
          dio: dio,
        ),
      AiProviderType.groq => GroqProvider(
          apiKey: config.aiApiKey,
          model: config.effectiveAiModel,
          dio: dio,
        ),
    };
    return SummarizerOrchestrator(
      sourceAdapter: adapter,
      llmProvider: llmProvider,
    );
  };
});

class SummarizerState {
  const SummarizerState({
    this.isLoading = false,
    this.progress,
    this.error,
    this.lastUrl,
    this.lastLimit = 200,
  });

  final bool isLoading;
  final SummarizationProgress? progress;
  final AppException? error;
  final String? lastUrl;
  final int lastLimit;
}

class SummarizerNotifier extends Notifier<SummarizerState> {
  CancelToken? _activeCancelToken;

  @override
  SummarizerState build() {
    ref.onDispose(() {
      _activeCancelToken?.cancel('Notifier disposed');
      _activeCancelToken = null;
    });
    return const SummarizerState();
  }

  Future<SummaryResult?> summarize({
    required String url,
    int commentLimit = 200,
  }) async {
    final trimmedUrl = url.trim();

    // Validate URL via registered source adapters before entering loading state.
    final isSupportedUrl = ref
        .read(commentSourceAdaptersProvider)
        .any((adapter) => adapter.canHandle(trimmedUrl));
    if (!isSupportedUrl) {
      state = SummarizerState(
        error: const InvalidUrlException(),
        lastUrl: trimmedUrl,
        lastLimit: commentLimit,
      );
      return null;
    }

    final config =
        ref.read(byokConfigProvider).value ?? const ByokConfig();
    if (!config.isConfigured) {
      state = SummarizerState(
        error: const ApiKeyRejectedException(
          'API Key belum lengkap. Atur YouTube & AI Key di Setelan.',
        ),
        lastUrl: trimmedUrl,
        lastLimit: commentLimit,
      );
      return null;
    }

    _activeCancelToken?.cancel('Replaced by new request');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    state = SummarizerState(
      isLoading: true,
      progress: SummarizationProgress.fromStage(
        SummarizationStage.fetchingMetadata,
      ),
      lastUrl: trimmedUrl,
      lastLimit: commentLimit,
    );

    try {
      final orchestrator =
          ref.read(summarizerOrchestratorFactoryProvider)(config);
      final result = await orchestrator.summarize(
        url: trimmedUrl,
        commentLimit: commentLimit,
        cancelToken: cancelToken,
        onProgress: (progress) {
          if (_activeCancelToken == cancelToken) {
            state = SummarizerState(
              isLoading: true,
              progress: progress,
              lastUrl: trimmedUrl,
              lastLimit: commentLimit,
            );
          }
        },
      );

      // Abort before touching other providers if reload/dispose occurred mid-flight.
      if (_activeCancelToken != cancelToken) {
        return null;
      }

      _activeCancelToken = null;
      state = SummarizerState(
        lastUrl: trimmedUrl,
        lastLimit: commentLimit,
      );

      await ref.read(recentSummariesProvider.notifier).addOrReplace(result);
      return result;
    } on RequestCancelledException {
      if (_activeCancelToken == cancelToken) {
        _activeCancelToken = null;
        state = SummarizerState(
          lastUrl: trimmedUrl,
          lastLimit: commentLimit,
        );
      }
      return null;
    } on AppException catch (error) {
      if (_activeCancelToken == cancelToken) {
        _activeCancelToken = null;
        state = SummarizerState(
          error: error,
          lastUrl: trimmedUrl,
          lastLimit: commentLimit,
        );
      }
      return null;
    } catch (_) {
      if (_activeCancelToken == cancelToken) {
        _activeCancelToken = null;
        state = SummarizerState(
          error: const UnexpectedApiException(),
          lastUrl: trimmedUrl,
          lastLimit: commentLimit,
        );
      }
      return null;
    }
  }

  void cancel() {
    final token = _activeCancelToken;
    _activeCancelToken = null;
    token?.cancel('Cancelled by user');
    state = SummarizerState(
      lastUrl: state.lastUrl,
      lastLimit: state.lastLimit,
    );
  }

  void clearError() {
    if (state.error == null) return;
    state = SummarizerState(
      isLoading: state.isLoading,
      progress: state.progress,
      lastUrl: state.lastUrl,
      lastLimit: state.lastLimit,
    );
  }
}

final summarizerProvider =
    NotifierProvider<SummarizerNotifier, SummarizerState>(
  SummarizerNotifier.new,
);

/// Local SQLite history repository; overridable with [InMemoryHistoryRepository] in tests.
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  final db = HistoryDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Persistent summary history backed by local SQLite.
class RecentSummariesNotifier extends AsyncNotifier<List<SummaryResult>> {
  @override
  Future<List<SummaryResult>> build() {
    return ref.read(historyRepositoryProvider).getAll();
  }

  Future<void> addOrReplace(SummaryResult result) async {
    await ref.read(historyRepositoryProvider).upsert(result);
    final current = state.value ?? const <SummaryResult>[];
    final updated = [
      result,
      for (final item in current)
        if (item.videoMetadata.videoId != result.videoMetadata.videoId) item,
    ];
    state = AsyncData(List.unmodifiable(updated));
  }

  Future<void> removeByVideoId(String videoId) async {
    await ref.read(historyRepositoryProvider).deleteByVideoId(videoId);
    final current = state.value ?? const <SummaryResult>[];
    state = AsyncData(
      List.unmodifiable([
        for (final item in current)
          if (item.videoMetadata.videoId != videoId) item,
      ]),
    );
  }

  Future<void> clear() async {
    await ref.read(historyRepositoryProvider).clearAll();
    state = const AsyncData(<SummaryResult>[]);
  }
}

final recentSummariesProvider =
    AsyncNotifierProvider<RecentSummariesNotifier, List<SummaryResult>>(
  RecentSummariesNotifier.new,
);
