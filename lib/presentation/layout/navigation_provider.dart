import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_destination.dart';

/// Sub-pages nested inside the Settings tab on wide screens (>= 600px) and
/// pushed onto the root Navigator on narrow mobile layouts (< 600px).
enum SettingsSubPage {
  connectionApi,
  appearance,
  platformData,
}

class SettingsSubPageNotifier extends Notifier<SettingsSubPage?> {
  @override
  SettingsSubPage? build() => null;

  void open(SettingsSubPage page) {
    state = page;
  }

  void close() {
    if (state != null) {
      state = null;
    }
  }
}

final settingsSubPageProvider =
    NotifierProvider<SettingsSubPageNotifier, SettingsSubPage?>(
  SettingsSubPageNotifier.new,
);

class NavigationNotifier extends Notifier<AppDestination> {
  @override
  AppDestination build() => AppDestination.home;

  void select(AppDestination destination) {
    // Always return Settings to its hub when switching tabs or re-tapping Settings.
    ref.read(settingsSubPageProvider.notifier).close();
    state = destination;
  }

  void selectIndex(int index) {
    select(AppDestination.values[index]);
  }
}

final navigationProvider =
    NotifierProvider<NavigationNotifier, AppDestination>(
  NavigationNotifier.new,
);
