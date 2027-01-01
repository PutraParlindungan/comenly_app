import 'package:material_ui/material_ui.dart';

/// Semantic color tokens exposed via ThemeExtension so widgets avoid
/// repeating brightness checks for sentiment bars, muted surfaces, and dividers.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.positive,
    required this.neutral,
    required this.negative,
    required this.warning,
    required this.surfaceMuted,
    required this.textSecondary,
    required this.subtleDivider,
  });

  final Color positive;
  final Color neutral;
  final Color negative;
  final Color warning;
  final Color surfaceMuted;
  final Color textSecondary;
  final Color subtleDivider;

  /// Maps polarity labels ('Positif', 'Negatif', 'Netral') to semantic accent tokens.
  Color colorForPolarity(String polarity) {
    return switch (polarity.trim().toLowerCase()) {
      'positif' => positive,
      'negatif' => negative,
      _ => neutral,
    };
  }

  @override
  AppSemanticColors copyWith({
    Color? positive,
    Color? neutral,
    Color? negative,
    Color? warning,
    Color? surfaceMuted,
    Color? textSecondary,
    Color? subtleDivider,
  }) {
    return AppSemanticColors(
      positive: positive ?? this.positive,
      neutral: neutral ?? this.neutral,
      negative: negative ?? this.negative,
      warning: warning ?? this.warning,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textSecondary: textSecondary ?? this.textSecondary,
      subtleDivider: subtleDivider ?? this.subtleDivider,
    );
  }

  @override
  AppSemanticColors lerp(covariant AppSemanticColors? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      positive: Color.lerp(positive, other.positive, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      subtleDivider: Color.lerp(subtleDivider, other.subtleDivider, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>()!;
}
