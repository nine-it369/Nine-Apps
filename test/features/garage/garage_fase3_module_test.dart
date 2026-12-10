import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/garage/data/datasources/garage_remote_datasource.dart';
import 'package:nine_apps/features/garage/data/repositories/garage_repository_impl.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_availability_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/package_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/regency_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/service_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/variant_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/workshop_entity.dart';
import 'package:nine_apps/features/garage/domain/repositories/i_garage_repository.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_customer_bookings_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_packages_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_variants_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_vouchers_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_workshops_usecase.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_state.dart';
import 'package:nine_apps/features/garage/presentation/blocs/garage_landing_bloc.dart';
import 'package:nine_apps/features/garage/presentation/blocs/garage_landing_event.dart';
import 'package:nine_apps/features/garage/presentation/blocs/garage_landing_state.dart';
import 'package:nine_apps/features/garage/presentation/blocs/spk_list_bloc.dart';
import 'package:nine_apps/features/garage/presentation/blocs/spk_list_event.dart';
import 'package:nine_apps/features/garage/presentation/blocs/spk_list_state.dart';
import 'package:nine_apps/features/garage/presentation/screens/garage_landing_screen.dart';
import 'package:nine_apps/features/garage/presentation/screens/spk_list_screen.dart';
import 'package:nine_apps/features/garage/presentation/widgets/dialogs/booking_detail_modal.dart';
import 'package:nine_apps/features/garage/presentation/widgets/review_section_widget.dart';
import 'package:nine_ui_app/nine_ui.dart';

class _FakeJsonAdapter implements HttpClientAdapter {
  final Map<String, dynamic> body;
  final int statusCode;

  const _FakeJsonAdapter(this.body, {this.statusCode = 200});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _StubGarageRepository implements IGarageRepository {
  bool failAll = false;
  bool emptyBookings = false;

  static final List<BookingEntity> sampleBookings = [
    const BookingEntity(
      id: 1,
      bookingTicket: 'BK-SUR-202611',
      customerName: 'Aditya Pratama',
      customerPhone: '081234567890',
      custAddress: 'Jl. Mayjen Sungkono 89',
      cityId: 1,
      vehicleType: 'car',
      vehicleModel: 'Honda HR-V',
      vehiclePlat: 'B 1999 NNE',
      vehicleColor: 'Hitam',
      workshopId: 1,
      workshopName: 'Nine Garage Surabaya',
      bookingDate: '2026-11-04',
      hour: '10:30',
      referralSource: 'Instagram',
      itemNames: ['Retrofit BiLED Matrix Laser Pro'],
      subTotal: 1500000,
      discountAmount: 100000,
      totalAmount: 1400000,
      status: 'pending',
    ),
    const BookingEntity(
      id: 2,
      bookingTicket: 'BK-TGR-202612',
      customerName: 'Aditya Pratama',
      customerPhone: '081234567890',
      custAddress: 'Jl. Daan Mogot 16',
      cityId: 2,
      vehicleType: 'car',
      vehicleModel: 'Toyota Innova Zenix',
      vehiclePlat: 'B 8888 LIVE',
      vehicleColor: 'Putih',
      workshopId: 2,
      workshopName: 'Arcadia Daan Mogot',
      bookingDate: '2026-11-08',
      hour: '13:00',
      referralSource: 'Google',
      itemNames: ['Pasang Foglamp BiLED PF2'],
      subTotal: 964900,
      totalAmount: 964900,
      status: 'confirmed',
    ),
    const BookingEntity(
      id: 3,
      bookingTicket: 'BK-JKT-202610',
      customerName: 'Aditya Pratama',
      customerPhone: '081234567890',
      custAddress: 'Jl. Jelambar Baru',
      cityId: 2,
      vehicleType: 'motorcycle',
      vehicleModel: 'Honda PCX 160',
      vehiclePlat: 'B 3456 NNE',
      vehicleColor: 'Abu',
      workshopId: 2,
      workshopName: 'Arcadia Daan Mogot',
      bookingDate: '2026-10-12',
      hour: '11:00',
      referralSource: 'Teman',
      itemNames: ['Pasang Klakson Keong 12V'],
      subTotal: 250000,
      totalAmount: 250000,
      status: 'completed',
    ),
  ];

  @override
  Future<Either<Failure, List<WorkshopEntity>>> getWorkshops() async {
    if (failAll) return Either.left(const ServerFailure('Gagal memuat cabang'));
    return Either.right(const [
      WorkshopEntity(
        id: 1,
        name: 'Arcadia Daan Mogot',
        code: 'TGR',
        address: 'Ruko Jl. Arcadia Daan Mogot No. 16-17, Tangerang',
        city: 'Tangerang',
      ),
      WorkshopEntity(
        id: 2,
        name: 'Nine Garage Surabaya',
        code: 'SBY',
        address: 'Jl. Mayjen Sungkono No. 89, Surabaya',
        city: 'Surabaya',
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<PackageEntity>>> getPackages() async {
    if (failAll) return Either.left(const ServerFailure('Gagal memuat paket'));
    return Either.right(const [
      PackageEntity(
        id: 1,
        name: 'Paket Q6PRO - SET BiLED Matrix 3.0"',
        description: 'Projector BiLED 3.0", wiring relay set & leveling digital.',
        price: 1239600,
        nowPrice: 924900,
        benefits: ['180 menit'],
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<VoucherEntity>>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  }) async {
    if (failAll) return Either.left(const ServerFailure('Gagal memuat voucher'));
    return Either.right(const [
      VoucherEntity(
        id: 1,
        code: 'BENGKEL50',
        name: 'Diskon Perdana Servis',
        discountCar: 50000,
        discountMotorcycle: 25000,
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<VariantEntity>>> getVariants({
    int? workshopId,
    int? categoryId,
    String? search,
    String? vehicleType,
    bool? isEv,
    int? page,
    int? limit,
  }) async {
    if (failAll) return Either.left(const ServerFailure('Gagal memuat varian'));
    return Either.right(const [
      VariantEntity(
        id: 1,
        productId: 1,
        productName: 'BiLED Projector 2.5"',
        name: 'BP5 Shroud RGB',
        price: 417800,
        nowPrice: 279900,
      ),
      VariantEntity(
        id: 2,
        productId: 2,
        productName: 'Klakson Keong 12V',
        name: 'Waterproof 115dB',
        price: 195000,
        nowPrice: 145000,
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<BookingEntity>>> getCustomerBookings() async {
    if (failAll) return Either.left(const ServerFailure('Gagal memuat riwayat'));
    if (emptyBookings) return Either.right(const []);
    return Either.right(sampleBookings);
  }

  @override
  Future<Either<Failure, List<ServiceEntity>>> getServices({String? vehicleType}) async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<RegencyEntity>>> searchRegencies(String query) async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<BookingAvailabilityEntity>>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? excludeTicket,
  }) async =>
      Either.right(const []);

  @override
  Future<Either<Failure, void>> previewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
    required List<int> serviceIds,
    required List<int> packageIds,
    required bool isEv,
  }) async =>
      Either.right(null);

  @override
  Future<Either<Failure, void>> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  }) async =>
      Either.right(null);

  @override
  Future<Either<Failure, VoucherValidationResultEntity>> validateVoucher({
    required int voucherId,
    required String vehicleType,
    required String bookingDate,
    required String hour,
    required bool isEv,
    required int workshopId,
    required List<int> serviceIds,
    required List<int> packageIds,
  }) async =>
      Either.right(const VoucherValidationResultEntity(valid: true, discountAmount: 0));

  @override
  Future<Either<Failure, BookingEntity>> submitBooking(BookingEntity booking) async =>
      Either.right(booking);

  @override
  Future<Either<Failure, BookingEntity>> updateBooking(
    String ticket,
    BookingEntity booking,
  ) async =>
      Either.right(booking);

  @override
  Future<Either<Failure, BookingEntity>> getBookingByTicket(String ticket) async =>
      Either.right(sampleBookings.first);
}

GarageLandingBloc _createLandingBloc(_StubGarageRepository repo) {
  return GarageLandingBloc(
    getWorkshopsUseCase: GetWorkshopsUseCase(repo),
    getPackagesUseCase: GetPackagesUseCase(repo),
    getVouchersUseCase: GetVouchersUseCase(repo),
    getVariantsUseCase: GetVariantsUseCase(repo),
    getCustomerBookingsUseCase: GetCustomerBookingsUseCase(repo),
  );
}

SpkListBloc _createSpkBloc(_StubGarageRepository repo) {
  return SpkListBloc(
    getCustomerBookingsUseCase: GetCustomerBookingsUseCase(repo),
  );
}

void main() {
  group('Garage Fase 3 — DataSource, Repository & BLoC Tests', () {
    test('GarageRemoteDataSourceImpl.getCustomerBookings parses booking list & handles errors',
        () async {
      final api = ApiClient.create(customBaseUrl: 'https://garage.test');
      api.dio.httpClientAdapter = const _FakeJsonAdapter({
        'data': {
          'bookings': [
            {
              'id': 11,
              'booking_ticket': 'BK-API-001',
              'customer_name': 'Budi',
              'customer_phone': '08123456789',
              'cust_address': 'Jl. Sudirman',
              'city_id': 1,
              'vehicle_type': 'car',
              'vehicle_model': 'CR-V',
              'vehicle_plat': 'B 1111 AA',
              'vehicle_color': 'Hitam',
              'workshop_id': 1,
              'booking_date': '2026-12-20',
              'hour': '10:00',
              'referral_source': 'Google',
              'sub_total': 500000,
              'total_amount': 500000,
              'status': 'confirmed',
            },
          ],
        },
      });
      final repo = GarageRepositoryImpl(GarageRemoteDataSourceImpl(api));
      final res = await repo.getCustomerBookings();
      res.fold(
        (f) => fail('Expected bookings list, got: ${f.message}'),
        (list) {
          expect(list.length, 1);
          expect(list.first.bookingTicket, 'BK-API-001');
          expect(list.first.status, 'confirmed');
        },
      );

      api.dio.httpClientAdapter = const _FakeJsonAdapter({'message': 'error'}, statusCode: 500);
      final errRes = await repo.getCustomerBookings();
      expect(errRes.isLeft, isTrue);
    });

    test('GarageLandingBloc loads data, filters active bookings & categories in O(n)', () async {
      final repo = _StubGarageRepository();
      final bloc = _createLandingBloc(repo)..add(const LoadGarageLandingEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.status, GarageLandingStatus.loaded);
      expect(bloc.state.workshops.length, 2);
      expect(bloc.state.packages.length, 1);
      expect(bloc.state.vouchers.length, 1);
      expect(bloc.state.activeBookings.length, 2); // completed excluded

      bloc.add(const SelectGarageCategoryEvent('klakson'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredVariants.length, 1);
      expect(bloc.state.filteredVariants.first.productName, contains('Klakson'));

      bloc.add(const SelectGarageCategoryEvent('all'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredVariants.length, 2);
      await bloc.close();

      repo.failAll = true;
      final failBloc = _createLandingBloc(repo)..add(const LoadGarageLandingEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(failBloc.state.status, GarageLandingStatus.error);
      await failBloc.close();
    });

    test('SpkListBloc filters pending, confirmed, completed, and handles error state', () async {
      final repo = _StubGarageRepository();
      final bloc = _createSpkBloc(repo)..add(const LoadSpkListEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.status, SpkListStatus.loaded);
      expect(bloc.state.filteredBookings.length, 3);

      bloc.add(const SelectSpkFilterEvent(SpkStatusFilter.pending));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredBookings.length, 1);
      expect(bloc.state.filteredBookings.first.bookingTicket, 'BK-SUR-202611');

      bloc.add(const SelectSpkFilterEvent(SpkStatusFilter.confirmed));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredBookings.length, 1);

      bloc.add(const SelectSpkFilterEvent(SpkStatusFilter.completed));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredBookings.length, 1);
      await bloc.close();

      repo.failAll = true;
      final failBloc = _createSpkBloc(repo)..add(const LoadSpkListEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(failBloc.state.status, SpkListStatus.error);
      await failBloc.close();
    });

    test('GarageStatusHelper maps all statuses cleanly', () {
      expect(GarageStatusHelper.label('pending'), 'Menunggu');
      expect(GarageStatusHelper.label('confirmed'), 'Dikonfirmasi');
      expect(GarageStatusHelper.label('checked_in'), 'Check-In');
      expect(GarageStatusHelper.label('in_progress'), 'Dikerjakan');
      expect(GarageStatusHelper.label('completed'), 'Selesai');
      expect(GarageStatusHelper.label('cancelled'), 'Dibatalkan');
      expect(GarageStatusHelper.tone('completed'), NineTone.success);
      expect(GarageStatusHelper.tone('cancelled'), NineTone.danger);
    });
  });

  group('Garage Fase 3 — Widget & Responsiveness Tests (360x640, 390x844, 768x1024)', () {
    const viewports = <String, Size>{
      'Small Phone 360x640': Size(360, 640),
      'Standard Phone 390x844': Size(390, 844),
      'Tablet 768x1024': Size(768, 1024),
    };

    for (final entry in viewports.entries) {
      testWidgets('GarageLandingScreen renders cleanly without overflow on ${entry.key}',
          (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = _StubGarageRepository();
        final bloc = _createLandingBloc(repo)..add(const LoadGarageLandingEvent());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider.value(
              value: bloc,
              child: const GarageLandingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nine Garage®'), findsOneWidget);
        expect(find.text('Buat Reservasi Servis (Booking)'), findsOneWidget);
        expect(find.text('#BK-SUR-202611'), findsOneWidget);
        expect(find.text('Arcadia Daan Mogot'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('GarageLandingScreen opens BookingDetailModal and copies voucher code',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _StubGarageRepository();
      final bloc = _createLandingBloc(repo)..add(const LoadGarageLandingEvent());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(
            value: bloc,
            child: const GarageLandingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open BookingDetailModal from active booking card
      await tester.ensureVisible(find.text('#BK-SUR-202611'));
      await tester.tap(find.text('#BK-SUR-202611'));
      await tester.pumpAndSettle();

      expect(find.text('Salin Nomor Tiket'), findsOneWidget);
      await tester.tap(find.text('Salin Nomor Tiket'));
      await tester.pumpAndSettle();
      expect(find.textContaining('disalin'), findsOneWidget);

      // Copy voucher code
      await tester.ensureVisible(find.text('Salin Kode'));
      await tester.tap(find.text('Salin Kode'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BENGKEL50'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SpkListScreen renders cleanly on 360x640, filters tabs, and shows empty state',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _StubGarageRepository();
      final bloc = _createSpkBloc(repo)..add(const LoadSpkListEvent());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(
            value: bloc,
            child: const SpkListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Booking & SPK'), findsOneWidget);
      expect(find.text('#BK-SUR-202611'), findsOneWidget);

      await tester.ensureVisible(find.text('Selesai').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selesai').first);
      await tester.pumpAndSettle();
      expect(find.text('#BK-JKT-202610'), findsOneWidget);
      expect(find.text('#BK-SUR-202611'), findsNothing);
      expect(tester.takeException(), isNull);

      // Empty state check
      repo.emptyBookings = true;
      bloc.add(const LoadSpkListEvent());
      await tester.pumpAndSettle();
      expect(find.text('Belum Ada Riwayat SPK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReviewSectionWidget integrates NineCountdownTimer and NineSignaturePad lock flow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ReviewSectionWidget(
              state: const BookingState(
                currentStep: 5,
                customerName: 'Aditya Pratama',
                customerPhone: '081234567890',
                custAddress: 'Jl. Kebon Jeruk',
                cityName: 'Jakarta Barat',
                vehicleModel: 'Honda HR-V',
                vehiclePlat: 'B 1999 NNE',
                vehicleColor: 'Hitam',
                selectedHour: '10:00',
                reviewSecondsRemaining: 180,
              ),
              onApplyVoucher: (_) {},
              onApplyVoucherCode: (_) {},
              onRemoveVoucher: () {},
              onToggleApplyDiscount: (_) {},
              onEditStep: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(NineCountdownTimer), findsOneWidget);
      expect(find.byType(NineSignaturePad), findsOneWidget);
      expect(find.text('Tanda Tangan Persetujuan E-SPK'), findsOneWidget);

      // Scroll to signature pad and draw a horizontal stroke inside canvas
      final padFinder = find.byType(NineSignaturePad);
      await tester.ensureVisible(padFinder);
      await tester.pump();
      final rect = tester.getRect(padFinder);
      final startPoint = Offset(rect.left + 40, rect.top + 50);
      final gesture = await tester.startGesture(startPoint);
      await gesture.moveBy(const Offset(80, 0));
      await gesture.up();
      await tester.pump();

      expect(find.text('Siap'), findsOneWidget);

      // Lock and unlock signature
      await tester.ensureVisible(find.text('Kunci TTD'));
      await tester.tap(find.text('Kunci TTD'));
      await tester.pump();
      expect(find.text('Terkunci'), findsOneWidget);
      expect(find.text('Buka Kunci'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
