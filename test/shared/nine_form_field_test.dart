import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/theme/app_colors.dart';
import 'package:nine_apps/core/theme/app_radius.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/shared/widgets/forms/nine_form_widgets.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: child)),
      );

  test('screens, cards and panels are white', () {
    expect(AppTheme.lightTheme.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
    expect(AppColors.surfaceMuted, const Color(0xFFFFFFFF));
  });

  testWidgets('a field is white and fully round, and shows a ring on focus', (tester) async {
    await pump(tester, NineFormField(hint: 'Nama', onChanged: (_) {}));
    BoxDecoration shell() =>
        tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration! as BoxDecoration;

    expect(tester.getSize(find.byType(AnimatedContainer)).height, AppRadius.field * 2);
    expect(shell().color, const Color(0xFFFFFFFF));
    expect(shell().borderRadius, AppRadius.fieldRadius);
    expect(shell().boxShadow, isEmpty);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(shell().boxShadow, hasLength(1));
  });

  testWidgets('the search input clears its text and reports it', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var cleared = 0;
    await pump(
      tester,
      NineSearchInput(
        controller: controller,
        hint: 'Cari',
        onChanged: (_) {},
        onClear: () => cleared++,
      ),
    );
    expect(find.byTooltip('Hapus pencarian'), findsNothing);

    await tester.enterText(find.byType(TextField), 'biled');
    await tester.pump();
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(cleared, 1);
    expect(find.byTooltip('Hapus pencarian'), findsNothing);
  });
}
