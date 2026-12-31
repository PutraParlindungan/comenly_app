import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores non-sensitive app preferences such as theme mode and text scale.
/// API keys and secrets must never be stored here; use secure storage instead.
class PreferencesService {
  PreferencesService(this._prefs);

  static const String _themeModeKey = 'theme_mode';
  static const String _onboardingCompletedKey = 'has_completed_onboarding';
  static const String _textScaleKey = 'text_scale_factor';

  static const double minTextScale = 0.85;
  static const double maxTextScale = 1.30;
  static const double defaultTextScale = 1.0;
  static const double textScaleStep = 0.05;

  final SharedPreferences _prefs;

  /// Clamps and snaps scale to 5% increments to avoid floating-point drift.
  static double normalizeTextScale(double value) {
    final clamped = value.clamp(minTextScale, maxTextScale);
    return (clamped * 20).round() / 20.0;
  }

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

  double getTextScale() {
    final stored = _prefs.getDouble(_textScaleKey);
    if (stored == null || stored.isNaN) return defaultTextScale;
    return normalizeTextScale(stored);
  }

  Future<void> setTextScale(double scale) {
    return _prefs.setDouble(_textScaleKey, normalizeTextScale(scale));
  }
}
