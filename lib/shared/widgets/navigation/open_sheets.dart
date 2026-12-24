import 'package:flutter/material.dart';

/// Number of bottom sheets open inside the tabs. They open below the dock, so the dock
/// steps aside while there is one; otherwise it covers the last options.
final openSheets = ValueNotifier<int>(0);

/// Keeps [openSheets] up to date. Every tab needs its own instance.
class SheetObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _count(route, 1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _count(route, -1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _count(route, -1);

  void _count(Route<dynamic> route, int change) {
    if (route is ModalBottomSheetRoute) openSheets.value += change;
  }
}
