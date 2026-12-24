import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/app.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/router/app_router.dart';
import 'package:nine_apps/core/router/route_names.dart';

/// Every screen but GPS and dashcam, which are on hold.
const checkedRoutes = [
  RouteNames.accessories,
  RouteNames.mall,
  RouteNames.profile,
  RouteNames.homeSearch,
  RouteNames.driveClubLeaderboard,
  RouteNames.garage,
  RouteNames.garageSpk,
  RouteNames.booking,
  RouteNames.ticketLookup,
  RouteNames.mallCart,
  RouteNames.login,
  RouteNames.register,
  RouteNames.forgotPassword,
  RouteNames.editProfile,
  RouteNames.changePassword,
  RouteNames.vouchers,
  RouteNames.savedAddresses,
  RouteNames.addAddress,
  RouteNames.orderHistory,
  RouteNames.loyalty,
  RouteNames.family,
  RouteNames.eWarranty,
  RouteNames.vehicleHealth,
  RouteNames.invoices,
];

/// Fresh dependencies for every test, and the router back on Home afterwards.
void useFreshApp() {
  setUp(() async {
    await sl.reset();
    await configureDependencies();
  });
  tearDown(() => AppRouter.router.go(RouteNames.home));
}

/// Opens the whole app on a small phone.
Future<void> openApp(WidgetTester tester, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const NineApp());
  await tester.pumpAndSettle();
}

Future<void> showRoute(WidgetTester tester, String route) async {
  AppRouter.router.go(route);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

/// Layout errors since the last call, one line each.
List<String> takeLayoutErrors(WidgetTester tester) {
  final errors = <String>[];
  for (Object? e = tester.takeException(); e != null; e = tester.takeException()) {
    errors.add('$e'.split('\n').first);
  }
  return errors;
}

/// The findings of [guideline] on every screen in [checkedRoutes].
Future<List<String>> checkGuideline(
  WidgetTester tester,
  AccessibilityGuideline guideline,
) async {
  final semantics = tester.ensureSemantics();
  await openApp(tester);
  final problems = <String>[];
  for (final route in checkedRoutes) {
    await showRoute(tester, route);
    final result = await guideline.evaluate(tester);
    if (!result.passed) problems.add('$route\n${result.reason}');
  }
  semantics.dispose();
  return problems;
}
