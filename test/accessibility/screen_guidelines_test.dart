import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/router/route_names.dart';
import '../support/app_harness.dart';
import '../support/load_fonts.dart';

/// Every screen on a small phone: touch targets of at least 44pt, and layouts that
/// hold when the phone uses large text.
void main() {
  setUpAll(loadAppFonts);
  useFreshApp();

  testWidgets('touch targets are at least 44pt', (tester) async {
    final problems = await checkGuideline(tester, iOSTapTargetGuideline);
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  testWidgets('everything that can be tapped has a label', (tester) async {
    final problems = await checkGuideline(tester, labeledTapTargetGuideline);
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  for (final scale in [1.0, 1.4]) {
    testWidgets('no screen overflows at ${scale}x text', (tester) async {
      await openApp(tester, textScale: scale);
      final problems = <String>[];
      for (final route in [RouteNames.home, ...checkedRoutes]) {
        await showRoute(tester, route);
        problems.addAll(takeLayoutErrors(tester).map((e) => '$route: $e'));
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
