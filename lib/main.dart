import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'presentation/layout/responsive_shell.dart';
import 'presentation/providers/app_settings_providers.dart';
import 'presentation/screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ComenlyApp(),
    ),
  );
}

class ComenlyApp extends ConsumerWidget {
  const ComenlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final hasCompletedOnboarding = ref.watch(onboardingCompletedProvider);

    return MaterialApp(
      title: 'Comenly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: hasCompletedOnboarding
          ? const ResponsiveShell()
          : const OnboardingScreen(),
    );
  }
}
