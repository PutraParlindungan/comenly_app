import 'package:material_ui/material_ui.dart';

/// Color tokens aligned with Comenly's 90% neutral / 10% Sky Coastal accent system.
abstract final class AppColors {
  // Light palette
  static const Color lightBackground = Color(0xFFF7F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFF1F3F6);
  static const Color lightTextPrimary = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightDivider = Color(0xFFE5E7EB);
  static const Color lightAccent = Color(0xFF0284C7);
  static const Color lightOnAccent = Color(0xFFFFFFFF);

  // Dark palette (strictly neutral charcoal grays, never bluish)
  static const Color darkBackground = Color(0xFF0F0F0F);
  static const Color darkSurface = Color(0xFF181818);
  static const Color darkSurfaceMuted = Color(0xFF242424);
  static const Color darkTextPrimary = Color(0xFFF1F1F1);
  static const Color darkTextSecondary = Color(0xFFA1A1AA);
  static const Color darkDivider = Color(0xFF2C2C2C);
  static const Color darkAccent = Color(0xFF38BDF8);
  static const Color darkOnAccent = Color(0xFF071E2E);

  // Sky Coastal gradient stops (used exclusively for the brand mark)
  static const Color accentGradientStart = Color(0xFF0284C7);
  static const Color accentGradientEnd = Color(0xFF38BDF8);

  // Sentiment & status accents (restricted to dots, thin bars, and small text)
  static const Color lightPositive = Color(0xFF16A34A);
  static const Color lightNeutral = Color(0xFF94A3B8);
  static const Color lightNegative = Color(0xFFDC2626);
  static const Color lightWarning = Color(0xFFD97706);

  static const Color darkPositive = Color(0xFF22C55E);
  static const Color darkNeutral = Color(0xFF64748B);
  static const Color darkNegative = Color(0xFFEF4444);
  static const Color darkWarning = Color(0xFFF59E0B);
}
