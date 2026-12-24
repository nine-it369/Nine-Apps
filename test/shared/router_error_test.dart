import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/router/app_router.dart';
import '../support/app_harness.dart';

void main() {
  useFreshApp();

  testWidgets('an unknown link shows a page with a way back to Home', (tester) async {
    await openApp(tester);
    AppRouter.router.go('/tidak-ada');
    await tester.pumpAndSettle();
    expect(find.text('Halaman Tidak Ditemukan'), findsOneWidget);
    await tester.tap(find.text('Ke Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Tidak Ditemukan'), findsNothing);
  });
}
