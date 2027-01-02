import 'package:material_ui/material_ui.dart';

import 'app_breakpoints.dart';

/// Spacing and radius tokens keeping generous breathing room across screens.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double cardPadding = 20.0;
  static const double blockGap = 20.0;
  static const double sectionGap = 24.0;
  static const double desktopPadding = 32.0;

  static const double cardRadius = 18.0;
  static const double controlRadius = 12.0;
  static const double sentimentBarHeight = 7.0;

  /// Responsive padding applied inside each screen's scrollable view so desktop
  /// scrollbars stay flush against the right edge of the window.
  static EdgeInsets pagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < AppBreakpoints.mobileMaxWidth) {
      return const EdgeInsets.fromLTRB(lg, 0, lg, desktopPadding);
    }
    if (width <= AppBreakpoints.tabletMaxWidth) {
      return const EdgeInsets.fromLTRB(
        sectionGap,
        sectionGap,
        sectionGap,
        desktopPadding,
      );
    }
    return const EdgeInsets.fromLTRB(
      desktopPadding,
      desktopPadding,
      desktopPadding,
      desktopPadding,
    );
  }

  /// Responsive padding for pushed sub-pages that already render an [AppBar],
  /// keeping the desktop scrollbar flush against the right window edge.
  static EdgeInsets subPagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < AppBreakpoints.mobileMaxWidth) {
      return const EdgeInsets.fromLTRB(lg, lg, lg, desktopPadding);
    }
    if (width <= AppBreakpoints.tabletMaxWidth) {
      return const EdgeInsets.fromLTRB(
        sectionGap,
        lg,
        sectionGap,
        desktopPadding,
      );
    }
    return const EdgeInsets.fromLTRB(
      desktopPadding,
      sectionGap,
      desktopPadding,
      desktopPadding,
    );
  }
}
