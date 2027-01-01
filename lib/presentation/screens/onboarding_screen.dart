import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../providers/app_settings_providers.dart';
import '../widgets/comenly_logo.dart';

/// Three-slide first-run onboarding screen.
/// When [isReplay] is true (opened from Settings), finishing pops the route
/// without resetting the persisted onboarding flag.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.isReplay = false});

  final bool isReplay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _slideCount = 3;
  static const double _contentMaxWidth = 520.0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish({required AppDestination target}) async {
    // Select destination before completing onboarding because complete() flips
    // the root home immediately and may unmount this widget before disk I/O finishes.
    ref.read(navigationProvider.notifier).select(target);

    if (!widget.isReplay) {
      await ref.read(onboardingCompletedProvider.notifier).complete();
      return;
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _goToPage(int index) {
    final duration = AppMotion.of(context, AppMotion.medium);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: duration,
      curve: AppMotion.standard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isLastSlide = _currentPage == _slideCount - 1;

    Widget centeredSection(Widget child) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sectionGap,
            ),
            child: child,
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            centeredSection(
              Row(
                children: [
                  const ComenlyLogo(size: 30),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Comenly',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _finish(
                      target: widget.isReplay
                          ? AppDestination.settings
                          : AppDestination.home,
                    ),
                    child: const Text('Lewati'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                children: const [
                  _OnboardingSlide(
                    maxWidth: _contentMaxWidth,
                    icon: Icons.auto_awesome_outlined,
                    title: 'Baca intinya saja,\nbukan ribuan komentar.',
                    subtitle:
                        'Tempel link YouTube, langsung dapat ringkasan TL;DR, sentimen 2 lapisan, dan poin Pro vs Kontra.',
                    highlights: [
                      _SlideHighlight(
                        icon: Icons.insights_outlined,
                        title: 'Sentimen 2 lapisan',
                        description:
                            'Membedakan polaritas utama sekaligus nuansa bercanda dan sarkas.',
                      ),
                      _SlideHighlight(
                        icon: Icons.filter_alt_outlined,
                        title: 'Bebas spam & duplikat',
                        description:
                            'Komentar spam dibersihkan dulu sebelum dirangkum AI.',
                      ),
                    ],
                  ),
                  _OnboardingSlide(
                    maxWidth: _contentMaxWidth,
                    icon: Icons.lock_outline_rounded,
                    title: 'Gratis & privat\npakai sistem BYOK.',
                    subtitle:
                        'Gunakan API Key gratis milikmu sendiri. Key disimpan lokal secara terenkripsi hanya di perangkat ini.',
                    highlights: [
                      _SlideHighlight(
                        icon: Icons.shield_outlined,
                        title: 'Tersimpan lokal terenkripsi',
                        description:
                            'Tidak dikirim ke server pihak ketiga dan tidak pernah dicetak ke log.',
                      ),
                      _SlideHighlight(
                        icon: Icons.cloud_outlined,
                        title: 'Mode Langsung Pakai menyusul',
                        description:
                            'Opsi tanpa setup API Key via server Comenly sedang disiapkan untuk versi berikutnya.',
                      ),
                    ],
                  ),
                  _OnboardingSlide(
                    maxWidth: _contentMaxWidth,
                    icon: Icons.key_outlined,
                    title: 'Siap mulai\nmerangkum?',
                    subtitle:
                        'Cukup siapkan 2 API Key gratis sekali saja di halaman Setelan, atau jelajahi beranda lebih dulu.',
                    highlights: [
                      _SlideHighlight(
                        icon: Icons.ondemand_video_outlined,
                        title: '1. YouTube Data API Key',
                        description:
                            'Gratis dari Google Cloud Console untuk mengambil komentar video.',
                      ),
                      _SlideHighlight(
                        icon: Icons.psychology_outlined,
                        title: '2. Gemini atau Groq API Key',
                        description:
                            'Gratis dari Google AI Studio atau Groq Console untuk analisis AI.',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            centeredSection(
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _slideCount; i++)
                        AnimatedContainer(
                          duration: AppMotion.of(context, AppMotion.fast),
                          curve: AppMotion.standard,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == i ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _currentPage == i
                                ? colorScheme.primary
                                : semantic.subtleDivider,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sectionGap),
                  ClipRect(
                    child: AnimatedSize(
                      duration: AppMotion.of(context, AppMotion.medium),
                      reverseDuration: AppMotion.of(context, AppMotion.exit),
                      curve: AppMotion.standard,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: AppMotion.of(context, AppMotion.fast),
                        reverseDuration: AppMotion.of(context, AppMotion.exit),
                        switchInCurve: AppMotion.decelerate,
                        switchOutCurve: AppMotion.accelerate,
                        layoutBuilder: AppMotion.topAlignedLayoutBuilder,
                        transitionBuilder: AppMotion.fadeSlideTransition,
                        child: isLastSlide
                            ? Column(
                                key: const ValueKey('onboarding_final_cta'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: () => _finish(
                                        target: AppDestination.settings,
                                      ),
                                      child: const Text('Atur API Key Sekarang'),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  SizedBox(
                                    width: double.infinity,
                                    child: TextButton(
                                      onPressed: () =>
                                          _finish(target: AppDestination.home),
                                      child: const Text('Lewati, Lihat Dulu'),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                key: const ValueKey('onboarding_step_nav'),
                                children: [
                                  if (_currentPage > 0)
                                    TextButton(
                                      onPressed: () =>
                                          _goToPage(_currentPage - 1),
                                      child: const Text('Kembali'),
                                    )
                                  else
                                    const SizedBox.shrink(),
                                  const Spacer(),
                                  FilledButton(
                                    onPressed: () =>
                                        _goToPage(_currentPage + 1),
                                    child: const Text('Lanjut'),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.maxWidth,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.highlights,
  });

  final double maxWidth;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_SlideHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semanticColors;

    // Keep SingleChildScrollView full-width so the scrollbar stays flush with
    // the window edge while centering the slide body inside maxWidth.
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sectionGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: semantic.surfaceMuted,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.controlRadius),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 24, color: colorScheme.primary),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                Text(title, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.md),
                Text(subtitle, style: theme.textTheme.bodyLarge),
                const SizedBox(height: AppSpacing.sectionGap),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.cardPadding),
                    child: Column(
                      children: [
                        for (var i = 0; i < highlights.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              child: Divider(),
                            ),
                          _HighlightRow(item: highlights[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideHighlight {
  const _SlideHighlight({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({required this.item});

  final _SlideHighlight item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          item.icon,
          size: 20,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(item.description, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
