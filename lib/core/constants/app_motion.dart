import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 utilitarian motion tokens for Comenly.
/// Keeps transitions fast, consistent, GPU-composited, and respectful of OS
/// reduced-motion settings ([MediaQuery.disableAnimationsOf]).
abstract final class AppMotion {
  /// Micro-interactions: chips, nav highlights, icon swaps, pill toggles.
  static const Duration fast = Duration(milliseconds: 150);

  /// Standard content transitions: expand/collapse, sidebar, card swaps.
  static const Duration medium = Duration(milliseconds: 220);

  /// One-shot data emphasis (e.g. topic percentage bars entering view).
  static const Duration emphasis = Duration(milliseconds: 280);

  /// Faster asymmetric exit duration matching Material 3 motion guidelines.
  static const Duration exit = Duration(milliseconds: 120);

  /// Material 3 Standard easing curve (smooth, minimal overshoot).
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Decelerate curve for entering elements.
  static const Curve decelerate = Curves.easeOutCubic;

  /// Accelerate curve for exiting elements.
  static const Curve accelerate = Curves.easeInCubic;

  /// Returns [Duration.zero] when the OS disables animations for accessibility.
  static Duration of(BuildContext context, Duration base) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;
  }

  /// GPU-composited fade + subtle vertical slide for [AnimatedSwitcher].
  static Widget fadeSlideTransition(
    Widget child,
    Animation<double> animation, {
    Offset beginOffset = const Offset(0, 0.02),
  }) {
    final slideAnimation = Tween<Offset>(
      begin: beginOffset,
      end: Offset.zero,
    ).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: slideAnimation,
        child: child,
      ),
    );
  }

  /// Top-aligned layout builder for [AnimatedSwitcher] so cards of different
  /// heights transition smoothly without jumping from the vertical center.
  static Widget topAlignedLayoutBuilder(
    Widget? currentChild,
    List<Widget> previousChildren,
  ) {
    return Stack(
      alignment: Alignment.topCenter,
      children: <Widget>[
        ...previousChildren,
        ?currentChild,
      ],
    );
  }
}
