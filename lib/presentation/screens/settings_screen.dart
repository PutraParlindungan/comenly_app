import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/theme_mode_provider.dart';
import '../../data/models/byok_config.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../widgets/comenly_logo.dart';
import 'settings/appearance_settings_screen.dart';
import 'settings/connection_api_settings_screen.dart';
import 'settings/platform_data_settings_screen.dart';
import 'settings/settings_shared_widgets.dart';

/// Settings hub displaying 3 top-level categories plus the dynamic Comenly
/// version card.
/// - Mobile (< 600px): pushes sub-pages onto the root Navigator (hiding bottom
///   navigation bar and preserving Android predictive back).
/// - Tablet / Desktop (>= 600px): displays sub-pages inline inside the shell's
///   right pane so the left sidebar/rail remains visible.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isPromotingToMobileRoute = false;

  void _openSubPage(SettingsSubPage page) {
    final isMobile =
        MediaQuery.sizeOf(context).width < AppBreakpoints.mobileMaxWidth;
    if (isMobile) {
      _pushMobileRoute(page);
      return;
    }
    ref.read(settingsSubPageProvider.notifier).open(page);
  }

  void _pushMobileRoute(SettingsSubPage page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MobileSettingsSubPageHost(
          subPage: page,
          child: _buildSubPageWidget(page),
        ),
      ),
    );
  }

  Widget _buildSubPageWidget(SettingsSubPage page, {VoidCallback? onBack}) {
    return switch (page) {
      SettingsSubPage.connectionApi =>
        ConnectionApiSettingsScreen(key: ValueKey(page), onBack: onBack),
      SettingsSubPage.appearance =>
        AppearanceSettingsScreen(key: ValueKey(page), onBack: onBack),
      SettingsSubPage.platformData =>
        PlatformDataSettingsScreen(key: ValueKey(page), onBack: onBack),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.sizeOf(context).width < AppBreakpoints.mobileMaxWidth;
    final activeSubPage = ref.watch(settingsSubPageProvider);
    final isSettingsTabActive =
        ref.watch(navigationProvider) == AppDestination.settings;

    // If resized from wide (>= 600px) to mobile (< 600px) while an inline
    // sub-page is active, promote it to a root mobile route to avoid a double AppBar.
    if (isMobile &&
        activeSubPage != null &&
        isSettingsTabActive &&
        !_isPromotingToMobileRoute) {
      _isPromotingToMobileRoute = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _isPromotingToMobileRoute = false;
        if (!mounted) return;
        final stillMobile =
            MediaQuery.sizeOf(context).width < AppBreakpoints.mobileMaxWidth;
        final currentSubPage = ref.read(settingsSubPageProvider);
        final stillOnSettings =
            ref.read(navigationProvider) == AppDestination.settings;
        if (!stillMobile || currentSubPage == null || !stillOnSettings) return;

        ref.read(settingsSubPageProvider.notifier).close();
        _pushMobileRoute(currentSubPage);
      });
    }

    final inlineSubPage = isMobile ? null : activeSubPage;

    return PopScope(
      canPop: !(isSettingsTabActive && inlineSubPage != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && inlineSubPage != null) {
          ref.read(settingsSubPageProvider.notifier).close();
        }
      },
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        reverseDuration: AppMotion.of(context, AppMotion.exit),
        switchInCurve: AppMotion.decelerate,
        switchOutCurve: AppMotion.accelerate,
        transitionBuilder: AppMotion.fadeSlideTransition,
        child: inlineSubPage != null
            ? _buildSubPageWidget(
                inlineSubPage,
                onBack: () =>
                    ref.read(settingsSubPageProvider.notifier).close(),
              )
            : _buildHub(context),
      ),
    );
  }

  Widget _buildHub(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final themeMode = ref.watch(themeModeProvider);
    final textScale = ref.watch(textScaleProvider);
    final appVersionAsync = ref.watch(appVersionProvider);
    final byokAsync = ref.watch(byokConfigProvider);

    final storedConfig = byokAsync.value ?? const ByokConfig();
    final themeModeLabel = switch (themeMode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'Sistem',
    };

    return ListView(
      key: const ValueKey('settings_hub'),
      padding: AppSpacing.pagePadding(context),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text('Setelan', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pilih kategori yang ingin diatur.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),

        // Grouped navigation menu for the 3 Settings sub-pages.
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _SettingsMenuRow(
                key: const Key('settings_menu_connection_api'),
                icon: Icons.key_outlined,
                title: 'Koneksi & API',
                badge: ConnectionStatusPill(
                  isConfigured: storedConfig.isConfigured,
                  isLoading: byokAsync.isLoading,
                ),
                subtitle: storedConfig.isConfigured
                    ? 'BYOK · ${storedConfig.aiProvider.label} · ${storedConfig.effectiveAiModel}'
                    : 'Mode koneksi, YouTube & AI API Key.',
                onTap: () => _openSubPage(SettingsSubPage.connectionApi),
              ),
              const Divider(
                indent: 52,
                endIndent: AppSpacing.cardPadding,
              ),
              _SettingsMenuRow(
                key: const Key('settings_menu_appearance'),
                icon: Icons.palette_outlined,
                title: 'Tampilan',
                subtitle:
                    'Tema: $themeModeLabel · Teks ${(textScale * 100).round()}%',
                onTap: () => _openSubPage(SettingsSubPage.appearance),
              ),
              const Divider(
                indent: 52,
                endIndent: AppSpacing.cardPadding,
              ),
              _SettingsMenuRow(
                key: const Key('settings_menu_platform_data'),
                icon: Icons.storage_outlined,
                title: 'Platform & Data',
                subtitle: 'Sumber YouTube & kelola riwayat lokal.',
                onTap: () => _openSubPage(SettingsSubPage.platformData),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.blockGap),

        // About / Dynamic App Version Card
        Card(
          key: const Key('about_app_card'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ComenlyLogo(size: 38),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Comenly',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          appVersionAsync.when(
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                            data: (info) {
                              if (info.displayVersion.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.surfaceMuted,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  info.displayVersion,
                                  key: const Key('app_version_text'),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Perangkum komentar YouTube dengan sentimen 2 lapisan.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsMenuRow extends StatelessWidget {
  const _SettingsMenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      ?badge,
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: semantic.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
