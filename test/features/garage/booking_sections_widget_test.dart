import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_availability_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_variant_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/package_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/service_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/variant_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/workshop_entity.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_state.dart';
import 'package:nine_apps/features/garage/presentation/widgets/review_section_widget.dart';
import 'package:nine_apps/features/garage/presentation/widgets/schedule_section_widget.dart';
import 'package:nine_apps/features/garage/presentation/widgets/service_section_widget.dart';
import 'package:nine_apps/features/garage/presentation/widgets/vehicle_section_widget.dart';
import 'package:nine_ui_app/nine_ui.dart';

void main() {
  group('Garage Booking Sections & NineCountdownTimer Widget Tests', () {
    testWidgets('NineCountdownTimer never overflows on narrow containers (360px fix)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final errors = <String>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString());
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: Center(
                child: SizedBox(
                  width: 110,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: NineCountdownTimer(
                      duration: Duration(seconds: 59),
                      prefixLabel: 'Kirim ulang',
                      darkSurface: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 2));
      } finally {
        FlutterError.onError = prev;
      }

      expect(errors, isEmpty, reason: errors.join('\n'));
    });

    testWidgets('VehicleSectionWidget renders and notifies updates', (tester) async {
      String? lastType;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: VehicleSectionWidget(
              vehicleType: 'car',
              isEv: false,
              vehicleModel: 'Honda HR-V',
              vehiclePlat: 'B 1999 NNE',
              vehicleColor: 'Hitam',
              onUpdated: ({vehicleType, isEv, model, plat, color}) {
                lastType = vehicleType ?? lastType;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Kendaraan'), findsWidgets);
      await tester.tap(find.text('Sepeda Motor'));
      await tester.pump();
      expect(lastType, 'motorcycle');
    });

    testWidgets('ServiceSectionWidget renders services, packages, variants, and toggles', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const service = ServiceEntity(
        id: 1,
        name: 'Pasang BiLED Pro',
        shortDesc: 'Instalasi rapi + setting cutoff',
        price: 450000,
        nowPrice: 400000,
        estimatedMinutes: 90,
        requiredTechnicians: 1,
        warrantyMonths: 12,
        vehicleType: 'car',
        isEv: false,
      );
      const pkg = PackageEntity(
        id: 2,
        name: 'Paket Retrofit Lengkap',
        description: 'BiLED + Shroud + Relay',
        price: 2450000,
        nowPrice: 2250000,
      );
      const variant = VariantEntity(
        id: 101,
        name: 'BiLED Matrix 3.0"',
        price: 1850000,
        nowPrice: 1750000,
        discPrice: 1750000,
        installationPrice: 350000,
        installationPricePromo: 250000,
        estimatedMinutes: 90,
        stock: 5,
      );

      var toggledService = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ServiceSectionWidget(
              state: const BookingState(
                availableServices: [service],
                availablePackages: [pkg],
                availableVariants: [variant],
                selectedServices: [service],
                selectedPackages: [pkg],
                selectedVariants: [BookingVariantItemEntity(variantId: 101)],
              ),
              onToggleService: (_) => toggledService = true,
              onTogglePackage: (_) {},
              onToggleVariant: (_, _) {},
              onSelectVariantChild: (_, _) {},
              onSelectPackageChild: (_, _, _) {},
              onToggleAddon: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paket Retrofit Lengkap'), findsOneWidget);
      expect(find.text('3 Terpilih'), findsOneWidget);

      await tester.tap(find.text('Jasa Servis'));
      await tester.pumpAndSettle();
      expect(find.text('Pasang BiLED Pro'), findsOneWidget);
      await tester.tap(find.text('Pasang BiLED Pro'));
      await tester.pump();
      expect(toggledService, isTrue);

      await tester.tap(find.text('Sparepart Saja'));
      await tester.pumpAndSettle();
      expect(find.text('BiLED Matrix 3.0"'), findsOneWidget);
    });

    testWidgets('ScheduleSectionWidget renders workshops and available slots', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const ws = WorkshopEntity(
        id: 1,
        name: 'Nine Garage Arcadia',
        code: 'ARC',
        address: 'Daan Mogot, Tangerang',
        city: 'Tangerang',
      );
      const slots = [
        BookingAvailabilityEntity(
          hour: '09:00',
          status: 'available',
          remainingCapacity: 3,
        ),
        BookingAvailabilityEntity(
          hour: '10:00',
          status: 'full',
          remainingCapacity: 0,
        ),
      ];

      String? pickedSlot;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ScheduleSectionWidget(
              workshops: const [ws],
              selectedWorkshop: ws,
              selectedDate: DateTime(2026, 12, 20),
              timeSlots: slots,
              selectedHour: '09:00',
              estimatedMinutes: 30,
              onSelectWorkshop: (_) {},
              onSelectDate: (_) {},
              onSelectTimeSlot: (slot) => pickedSlot = slot,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nine Garage Arcadia'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);
      await tester.tap(find.text('10:00 WIB'));
      expect(pickedSlot, isNull, reason: 'a full slot cannot be picked');
      await tester.tap(find.text('09:00 WIB'));
      await tester.pump();
      expect(pickedSlot, '09:00');
    });

    testWidgets('ReviewSectionWidget displays summary, vouchers, and price breakdown', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const ws = WorkshopEntity(
        id: 1,
        name: 'Nine Garage Arcadia',
        code: 'ARC',
        address: 'Daan Mogot',
        city: 'Tangerang',
      );
      const service = ServiceEntity(
        id: 1,
        name: 'Pasang BiLED Pro',
        shortDesc: 'Instalasi',
        price: 450000,
        nowPrice: 400000,
        estimatedMinutes: 90,
        requiredTechnicians: 1,
        warrantyMonths: 12,
        vehicleType: 'car',
        isEv: false,
      );
      const voucher = VoucherEntity(
        id: 4,
        code: 'NINE50',
        name: 'Diskon 50rb',
        discountCar: 50000,
        discountMotorcycle: 50000,
        minPurchase: 200000,
      );

      final bookingState = BookingState(
        customerName: 'Aditya Pratama',
        customerPhone: '628123456789',
        customerEmail: 'aditya@nine.id',
        vehicleModel: 'Honda HR-V',
        vehiclePlat: 'B 1999 NNE',
        selectedWorkshop: ws,
        selectedDate: DateTime(2026, 12, 20),
        selectedHour: '09:00',
        selectedServices: const [service],
        availableVouchers: const [voucher],
        appliedVoucher: voucher,
        voucherDiscount: 50000,
      );

      var removedVoucher = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ReviewSectionWidget(
              state: bookingState,
              onApplyVoucher: (_) {},
              onApplyVoucherCode: (_) {},
              onRemoveVoucher: () => removedVoucher = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aditya Pratama (628123456789)'), findsOneWidget);
      expect(find.text('Minggu, 20 Des 2026 • 09:00 WIB'), findsOneWidget);
      expect(find.text('Rp 350.000'), findsOneWidget);
      expect(find.text('Nine Garage Arcadia'), findsOneWidget);
      expect(find.text('Pasang BiLED Pro'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      expect(removedVoucher, isTrue);
    });
  });
}
