import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/features/garage/domain/utils/slot_calculator.dart';
import 'package:nine_apps/features/garage/presentation/widgets/dialogs/promo_terms_dialog.dart';
import 'package:nine_apps/features/garage/presentation/widgets/dialogs/slot_conflict_sheet.dart';

Widget _launcher(void Function(BuildContext) open) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(onPressed: () => open(context), child: const Text('open')),
          ),
        ),
      ),
    );

void main() {
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1.0;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
    ..resetPhysicalSize()
    ..resetDevicePixelRatio());

  testWidgets('SlotConflictSheet explains the conflict and picks a suggested slot on 360x640',
      (tester) async {
    String? picked;
    await tester.pumpWidget(
      _launcher(
        (context) => SlotConflictSheet.show(
          context: context,
          conflict: const SlotValidationResult(
            isValid: false,
            conflictingSlots: ['10:00'],
            conflictReasons: ['capacity'],
            suggestedSlots: ['13:00', '14:00'],
            requiredDuration: 120,
            requiredSlots: 2,
            requiredTechnicians: 2,
          ),
          onSelectSuggestedSlot: (slot) => picked = slot,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Waktu Tidak Tersedia'), findsOneWidget);
    expect(find.textContaining('120 menit'), findsOneWidget);
    await tester.tap(find.text('13:00'));
    await tester.pumpAndSettle();
    expect(picked, '13:00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('PromoTermsDialog renders the promo terms on 360x640', (tester) async {
    await tester.pumpWidget(_launcher(PromoTermsDialog.show));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Syarat & Ketentuan Diskon Promo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
