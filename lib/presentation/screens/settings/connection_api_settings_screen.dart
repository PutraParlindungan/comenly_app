import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/ai_models.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../data/models/byok_config.dart';
import '../../../domain/services/connection_test_service.dart';
import '../../providers/app_settings_providers.dart';
import '../../widgets/external_link_launcher.dart';
import 'settings_shared_widgets.dart';

/// Settings sub-page combining API connection mode and encrypted BYOK setup.
class ConnectionApiSettingsScreen extends ConsumerStatefulWidget {
  const ConnectionApiSettingsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<ConnectionApiSettingsScreen> createState() =>
      _ConnectionApiSettingsScreenState();
}

class _ConnectionApiSettingsScreenState
    extends ConsumerState<ConnectionApiSettingsScreen> {
  final TextEditingController _youtubeController = TextEditingController();
  final TextEditingController _aiController = TextEditingController();

  AiProviderType _selectedProvider = AiProviderType.gemini;
  String _selectedModel = AiModels.defaultGeminiModel;
  bool _obscureYoutubeKey = true;
  bool _obscureAiKey = true;
  bool _didHydrate = false;
  bool _isSaving = false;
  bool _isTesting = false;

  CancelToken? _activeCancelToken;
  ConnectionTestResult? _testResult;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(byokConfigProvider).value;
    if (initial != null) {
      _applyHydration(initial);
    }
    ref.listenManual<AsyncValue<ByokConfig>>(
      byokConfigProvider,
      (_, next) {
        final data = next.value;
        if (data != null && !_didHydrate && mounted) {
          setState(() => _applyHydration(data));
        }
      },
    );
  }

  @override
  void dispose() {
    _activeCancelToken?.cancel('Connection & API settings closed');
    _youtubeController.dispose();
    _aiController.dispose();
    super.dispose();
  }

  void _applyHydration(ByokConfig config) {
    if (_didHydrate) return;
    _didHydrate = true;
    _youtubeController.text = config.youtubeApiKey;
    _aiController.text = config.aiApiKey;
    _selectedProvider = config.aiProvider;
    _selectedModel = _resolveModelForProvider(
      config.aiProvider,
      config.aiModel,
    );
  }

  String _resolveModelForProvider(AiProviderType provider, String candidate) {
    final options = AiModels.forProvider(provider);
    final trimmed = candidate.trim();
    if (options.any((option) => option.id == trimmed)) {
      return trimmed;
    }
    return AiModels.defaultFor(provider);
  }

  ByokConfig _buildDraftConfig() {
    return ByokConfig(
      youtubeApiKey: _youtubeController.text.trim(),
      aiProvider: _selectedProvider,
      aiApiKey: _aiController.text.trim(),
      aiModel: _selectedModel,
    );
  }

  Future<void> _saveConfig() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(byokConfigProvider.notifier).save(_buildDraftConfig());
      if (!mounted) return;
      _showSnackBar('Konfigurasi API Key tersimpan aman di perangkat ini.');
    } on PlatformException {
      if (!mounted) return;
      _showSnackBar(
        'Gagal menyimpan API Key ke penyimpanan aman perangkat. Coba lagi.',
      );
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Terjadi kendala saat menyimpan konfigurasi API Key.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _runConnectionTest() async {
    if (_isTesting) {
      _activeCancelToken?.cancel('Cancelled by user');
      return;
    }

    final token = CancelToken();
    setState(() {
      _isTesting = true;
      _activeCancelToken = token;
      _testResult = null;
    });

    try {
      final result = await ref
          .read(connectionTestServiceProvider)
          .testAll(_buildDraftConfig(), cancelToken: token);

      if (!mounted) return;
      setState(() => _testResult = result);
    } finally {
      if (mounted) {
        setState(() {
          _isTesting = false;
          _activeCancelToken = null;
        });
      }
    }
  }

  Future<void> _confirmClearKeys() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua API Key?'),
        content: const Text(
          'YouTube API Key dan AI API Key yang tersimpan terenkripsi akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(byokConfigProvider.notifier).clear();
    } on PlatformException {
      if (!mounted) return;
      _showSnackBar(
        'Gagal menghapus API Key dari penyimpanan aman perangkat. Coba lagi.',
      );
      return;
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Terjadi kendala saat menghapus API Key.');
      return;
    }
    if (!mounted) return;

    setState(() {
      _youtubeController.clear();
      _aiController.clear();
      _selectedProvider = AiProviderType.gemini;
      _selectedModel = AiModels.defaultGeminiModel;
      _testResult = null;
    });
    _showSnackBar('Semua API Key telah dihapus dari perangkat.');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final byokAsync = ref.watch(byokConfigProvider);
    final storedConfig = byokAsync.value ?? const ByokConfig();

    final modelOptions = AiModels.forProvider(_selectedProvider);
    final activeModelId = _resolveModelForProvider(
      _selectedProvider,
      _selectedModel,
    );
    final activeOption = modelOptions.firstWhere(
      (option) => option.id == activeModelId,
      orElse: () => modelOptions.first,
    );

    return SettingsSubPageScaffold(
      title: 'Koneksi & API',
      onBack: widget.onBack,
      children: [
        // 1. API Connection Mode
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.cloud_sync_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Mode Koneksi API',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Pilih cara Comenly terhubung ke layanan YouTube dan AI.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ConnectionMode>(
                    segments: const [
                      ButtonSegment<ConnectionMode>(
                        value: ConnectionMode.byok,
                        label: Text('BYOK (Aktif)'),
                      ),
                      ButtonSegment<ConnectionMode>(
                        value: ConnectionMode.direct,
                        label: Text('Langsung Pakai'),
                        enabled: false,
                      ),
                    ],
                    selected: const {ConnectionMode.byok},
                    showSelectedIcon: false,
                    onSelectionChanged: (_) {},
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Mode Langsung Pakai (server tanpa setup key) segera hadir.',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.blockGap),

        // 2. BYOK Configuration
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.key_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Konfigurasi BYOK',
                            style: theme.textTheme.titleMedium,
                          ),
                          ConnectionStatusPill(
                            isConfigured: storedConfig.isConfigured,
                            isLoading: byokAsync.isLoading,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'API Key disimpan lokal secara terenkripsi dan tidak pernah dikirim ke server pihak ketiga.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'YouTube Data API Key',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('youtube_api_key_field'),
                  controller: _youtubeController,
                  obscureText: _obscureYoutubeKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    hintText: 'AIza...',
                    suffixIcon: IconButton(
                      tooltip: _obscureYoutubeKey
                          ? 'Tampilkan YouTube API Key'
                          : 'Sembunyikan YouTube API Key',
                      icon: Icon(
                        _obscureYoutubeKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(
                          () => _obscureYoutubeKey = !_obscureYoutubeKey,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Provider AI',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                InputDecorator(
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<AiProviderType>(
                      key: const Key('ai_provider_dropdown'),
                      value: _selectedProvider,
                      isExpanded: true,
                      items: [
                        for (final provider in AiProviderType.values)
                          DropdownMenuItem<AiProviderType>(
                            value: provider,
                            child: Text(provider.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedProvider = value;
                          _selectedModel = AiModels.defaultFor(value);
                          _testResult = null;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Model AI',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                InputDecorator(
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const Key('ai_model_dropdown'),
                      value: activeModelId,
                      isExpanded: true,
                      items: [
                        for (final option in modelOptions)
                          DropdownMenuItem<String>(
                            value: option.id,
                            child: Text(
                              option.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedModel = value);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  activeOption.description,
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  '${_selectedProvider.label} API Key',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('ai_api_key_field'),
                  controller: _aiController,
                  obscureText: _obscureAiKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    hintText: _selectedProvider == AiProviderType.gemini
                        ? 'AIza...'
                        : 'gsk_...',
                    suffixIcon: IconButton(
                      tooltip: _obscureAiKey
                          ? 'Tampilkan AI API Key'
                          : 'Sembunyikan AI API Key',
                      icon: Icon(
                        _obscureAiKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscureAiKey = !_obscureAiKey);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton(
                      key: const Key('save_byok_button'),
                      onPressed: _isSaving ? null : _saveConfig,
                      child: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('test_connection_button'),
                      onPressed: _runConnectionTest,
                      icon: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_tethering_rounded, size: 18),
                      label: Text(_isTesting ? 'Batalkan' : 'Tes Koneksi'),
                    ),
                    if (storedConfig.hasYoutubeKey || storedConfig.hasAiKey)
                      TextButton(
                        onPressed:
                            _isSaving || _isTesting ? null : _confirmClearKeys,
                        child: Text(
                          'Hapus Key',
                          style: TextStyle(color: semantic.negative),
                        ),
                      ),
                  ],
                ),
                ClipRect(
                  child: AnimatedSize(
                    duration: AppMotion.of(context, AppMotion.medium),
                    reverseDuration: AppMotion.of(context, AppMotion.exit),
                    curve: AppMotion.standard,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.medium),
                      reverseDuration: AppMotion.of(context, AppMotion.exit),
                      switchInCurve: AppMotion.decelerate,
                      switchOutCurve: AppMotion.accelerate,
                      layoutBuilder: AppMotion.topAlignedLayoutBuilder,
                      transitionBuilder: AppMotion.fadeSlideTransition,
                      child: _testResult != null
                          ? Padding(
                              key: ValueKey(_testResult),
                              padding:
                                  const EdgeInsets.only(top: AppSpacing.lg),
                              child:
                                  _ConnectionTestSummary(result: _testResult!),
                            )
                          : const SizedBox(
                              key: ValueKey('no_test_result'),
                              width: double.infinity,
                              height: 0,
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Cara membuat API Key gratis',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _GuideLinkButton(
                      label: 'YouTube Data API',
                      onTap: () =>
                          openExternalLink(context, AppLinks.youtubeApiGuide),
                    ),
                    _GuideLinkButton(
                      label: 'Gemini (AI Studio)',
                      onTap: () =>
                          openExternalLink(context, AppLinks.geminiApiKey),
                    ),
                    _GuideLinkButton(
                      label: 'Groq Console',
                      onTap: () =>
                          openExternalLink(context, AppLinks.groqApiKey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ConnectionTestSummary extends StatelessWidget {
  const _ConnectionTestSummary({required this.result});

  final ConnectionTestResult result;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ServiceCheckRow(check: result.youtube),
          const SizedBox(height: AppSpacing.sm),
          _ServiceCheckRow(check: result.ai),
        ],
      ),
    );
  }
}

class _ServiceCheckRow extends StatelessWidget {
  const _ServiceCheckRow({required this.check});

  final ServiceCheckResult check;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final color = check.isValid ? semantic.positive : semantic.negative;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            check.message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
        ),
      ],
    );
  }
}

class _GuideLinkButton extends StatelessWidget {
  const _GuideLinkButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.compact,
      ),
      icon: const Icon(Icons.open_in_new_rounded, size: 15),
      label: Text(label),
    );
  }
}
