import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores non-sensitive app preferences such as theme mode.
/// API keys and secrets must never be stored here; use secure storage instead.
class PreferencesService {
  PreferencesService(this._prefs);

  static const String _themeModeKey = 'theme_mode';
  static const String _onboardingCompletedKey = 'has_completed_onboarding';

  final SharedPreferences _prefs;

  ThemeMode getThemeMode() {
    final raw = _prefs.getString(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    return _prefs.setString(_themeModeKey, value);
  }

  bool hasCompletedOnboarding() {
    return _prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  Future<void> setOnboardingCompleted(bool completed) {
    return _prefs.setBool(_onboardingCompletedKey, completed);
  }
}
