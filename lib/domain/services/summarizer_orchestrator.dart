import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../data/adapters/comment_source_adapter.dart';
import '../../data/llm/llm_provider.dart';
import '../../data/models/summary_result.dart';
import 'comment_preprocessor.dart';
import 'prompt_builder.dart';
import 'summary_json_parser.dart';

/// Four concrete pipeline stages surfaced to the loading UI.
enum SummarizationStage {
  fetchingMetadata(
    label: 'Mengambil judul & metadata video...',
    progress: 0.20,
  ),
  fetchingComments(
    label: 'Mengunduh komentar YouTube...',
    progress: 0.50,
  ),
  preprocessing(
    label: 'Membersihkan spam & duplikat...',
    progress: 0.70,
  ),
  summarizing(
    label: 'Merangkum & menganalisis sentimen 2 lapisan...',
    progress: 0.90,
  );

  const SummarizationStage({
    required this.label,
    required this.progress,
  });

  final String label;
  final double progress;
}

class SummarizationProgress {
  const SummarizationProgress({
    required this.stage,
    required this.label,
    required this.progress,
  });

  factory SummarizationProgress.fromStage(SummarizationStage stage) {
    return SummarizationProgress(
      stage: stage,
      label: stage.label,
      progress: stage.progress,
    );
  }

  final SummarizationStage stage;
  final String label;
  final double progress;
}

/// Coordinates the full Phase 3 + Phase 4 pipeline:
/// metadata fetch -> comment fetch -> spam preprocessing -> LLM summarization -> JSON validation.
class SummarizerOrchestrator {
  const SummarizerOrchestrator({
    required this.sourceAdapter,
    required this.llmProvider,
    this.preprocessor = const CommentPreprocessor(),
    this.promptBuilder = const PromptBuilder(),
    this.jsonParser = const SummaryJsonParser(),
  });

  final CommentSourceAdapter sourceAdapter;
  final LlmProvider llmProvider;
  final CommentPreprocessor preprocessor;
  final PromptBuilder promptBuilder;
  final SummaryJsonParser jsonParser;

  Future<SummaryResult> summarize({
    required String url,
    int commentLimit = 200,
    CancelToken? cancelToken,
    void Function(SummarizationProgress progress)? onProgress,
  }) async {
    _throwIfCancelled(cancelToken);
    onProgress?.call(
      SummarizationProgress.fromStage(SummarizationStage.fetchingMetadata),
    );
    final metadata = await sourceAdapter.fetchMetadata(
      url,
      cancelToken: cancelToken,
    );

    _throwIfCancelled(cancelToken);
    onProgress?.call(
      SummarizationProgress.fromStage(SummarizationStage.fetchingComments),
    );
    final rawComments = await sourceAdapter.fetchComments(
      url,
      limit: commentLimit,
      cancelToken: cancelToken,
    );

    _throwIfCancelled(cancelToken);
    onProgress?.call(
      SummarizationProgress.fromStage(SummarizationStage.preprocessing),
    );
    final preprocessed = preprocessor.process(rawComments);
    if (preprocessed.comments.isEmpty) {
      throw const NoCommentsException(
        'Semua komentar yang ditemukan berupa spam atau teks kosong sehingga tidak dapat dirangkum.',
      );
    }

    _throwIfCancelled(cancelToken);
    onProgress?.call(
      SummarizationProgress.fromStage(SummarizationStage.summarizing),
    );
    final prompt = promptBuilder.build(
      metadata: metadata,
      comments: preprocessed.comments,
    );
    final rawJson = await llmProvider.generateJson(
      prompt,
      cancelToken: cancelToken,
    );

    _throwIfCancelled(cancelToken);
    final payload = jsonParser.parse(rawJson);

    return SummaryResult(
      videoMetadata: metadata,
      analyzedCommentCount: preprocessed.comments.length,
      filteredSpamCount: preprocessed.filteredSpamCount,
      provider: llmProvider.providerType,
      modelName: llmProvider.modelName,
      createdAt: DateTime.now(),
      payload: payload,
    );
  }

  void _throwIfCancelled(CancelToken? cancelToken) {
    if (cancelToken?.isCancelled ?? false) {
      throw const RequestCancelledException();
    }
  }
}
