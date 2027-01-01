import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'data/local/history_database.dart';
import 'data/local/preferences_service.dart';
import 'presentation/layout/responsive_shell.dart';
import 'presentation/providers/app_settings_providers.dart';
import 'presentation/screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HistoryDatabase.initializeForDesktop();
  final prefs = await SharedPreferences.getInstance();

  runApp(ComenlyAppRoot(prefs: prefs));
}

/// Hosts the root [ProviderScope] with an epoch key so triggering [appReloadProvider]
/// cleanly disposes active requests/controllers and rebuilds the entire app
/// while preserving persisted SQLite history, secure keys, and preferences.
class ComenlyAppRoot extends StatefulWidget {
  const ComenlyAppRoot({
    super.key,
    required this.prefs,
    this.extraOverrides = const [],
  });

  final SharedPreferences prefs;
  final List<Override> extraOverrides;

  @override
  State<ComenlyAppRoot> createState() => _ComenlyAppRootState();
}

class _ComenlyAppRootState extends State<ComenlyAppRoot> {
  int _reloadEpoch = 0;

  void _reloadApp() {
    if (!mounted) return;
    setState(() => _reloadEpoch++);
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey(_reloadEpoch),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(widget.prefs),
        appReloadProvider.overrideWithValue(_reloadApp),
        ...widget.extraOverrides,
      ],
      child: const ComenlyApp(),
    );
  }
}

class ComenlyApp extends ConsumerWidget {
  const ComenlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final hasCompletedOnboarding = ref.watch(onboardingCompletedProvider);
    final userTextScale = ref.watch(textScaleProvider);
    final textScaleNotifier = ref.read(textScaleProvider.notifier);

    return MaterialApp(
      title: 'Comenly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      scrollBehavior: const _CtrlZoomAwareScrollBehavior(),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        // Multiply system text scale with in-app zoom, clamped safely to avoid layout overflow.
        final effectiveScale = (mediaQuery.textScaler.scale(1.0) * userTextScale)
            .clamp(PreferencesService.minTextScale, 1.35);

        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(effectiveScale),
          ),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerSignal: (event) {
              if (event is PointerScrollEvent &&
                  HardwareKeyboard.instance.isControlPressed) {
                GestureBinding.instance.pointerSignalResolver.register(
                  event,
                  (resolvedEvent) {
                    if (resolvedEvent is PointerScrollEvent) {
                      if (resolvedEvent.scrollDelta.dy < 0) {
                        textScaleNotifier.zoomIn();
                      } else if (resolvedEvent.scrollDelta.dy > 0) {
                        textScaleNotifier.zoomOut();
                      }
                    }
                  },
                );
              }
            },
            child: CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.equal, control: true):
                    textScaleNotifier.zoomIn,
                const SingleActivator(
                  LogicalKeyboardKey.equal,
                  control: true,
                  shift: true,
                ): textScaleNotifier.zoomIn,
                const SingleActivator(LogicalKeyboardKey.add, control: true):
                    textScaleNotifier.zoomIn,
                const SingleActivator(
                  LogicalKeyboardKey.numpadAdd,
                  control: true,
                ): textScaleNotifier.zoomIn,
                const SingleActivator(LogicalKeyboardKey.minus, control: true):
                    textScaleNotifier.zoomOut,
                const SingleActivator(
                  LogicalKeyboardKey.numpadSubtract,
                  control: true,
                ): textScaleNotifier.zoomOut,
                const SingleActivator(LogicalKeyboardKey.digit0, control: true):
                    textScaleNotifier.reset,
                const SingleActivator(
                  LogicalKeyboardKey.numpad0,
                  control: true,
                ): textScaleNotifier.reset,
              },
              child: Focus(
                autofocus: true,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: hasCompletedOnboarding
          ? const ResponsiveShell()
          : const OnboardingScreen(),
    );
  }
}

/// Prevents scrollables from scrolling while Ctrl is held so Ctrl + Scroll
/// exclusively zooms text via the root pointer signal listener.
class _CtrlZoomAwareScrollBehavior extends MaterialScrollBehavior {
  const _CtrlZoomAwareScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return _CtrlZoomAwareScrollPhysics(
      parent: super.getScrollPhysics(context),
    );
  }
}

class _CtrlZoomAwareScrollPhysics extends ScrollPhysics {
  const _CtrlZoomAwareScrollPhysics({super.parent});

  @override
  _CtrlZoomAwareScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _CtrlZoomAwareScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) {
    if (HardwareKeyboard.instance.isControlPressed) {
      return false;
    }
    return super.shouldAcceptUserOffset(position);
  }
}
