import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_destination.dart';

class NavigationNotifier extends Notifier<AppDestination> {
  @override
  AppDestination build() => AppDestination.home;

  void select(AppDestination destination) {
    state = destination;
  }

  void selectIndex(int index) {
    state = AppDestination.values[index];
  }
}

final navigationProvider =
    NotifierProvider<NavigationNotifier, AppDestination>(
  NavigationNotifier.new,
);
