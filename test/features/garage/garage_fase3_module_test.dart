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
import 'package:nine_apps/features/garage/domain/entities/booking_history_page_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_addon_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_variant_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_status.dart';
import 'package:nine_apps/features/garage/domain/entities/garage_category_entity.dart';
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
import 'package:nine_apps/features/garage/presentation/blocs/booking_detail_bloc.dart';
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
import '../../support/load_fonts.dart';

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
  bool failDetail = false;
  int? bookingsStatusCode;
  int totalPages = 1;

  /// Second history page (backend page size is fixed): a no-show booking.
  static const BookingEntity olderNoShow = BookingEntity(
    id: 4,
    bookingTicket: 'BK-OLD-202601',
    customerName: '',
    customerPhone: '',
    custAddress: '',
    cityId: 0,
    vehicleType: 'car',
    vehicleModel: 'Honda Jazz',
    vehiclePlat: 'B 1234 OLD',
    vehicleColor: '',
    workshopId: 1,
    bookingDate: '2026-01-10',
    hour: '09:00',
    referralSource: '',
    subTotal: 450000,
    totalAmount: 450000,
    status: 'no_show',
  );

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
  Future<Either<Failure, List<PackageEntity>>> getPackages({
    String? vehicleType,
    bool? isEv,
    int? workshopId,
    int? maxPages,
  }) async {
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
        categoryId: 1,
        productName: 'BiLED Projector 2.5"',
        name: 'BP5 Shroud RGB',
        price: 417800,
        nowPrice: 279900,
      ),
      VariantEntity(
        id: 2,
        productId: 2,
        categoryId: 5,
        productName: 'Klakson Keong 12V',
        name: 'Waterproof 115dB',
        price: 195000,
        nowPrice: 145000,
      ),
    ]);
  }

  @override
  Future<Either<Failure, BookingHistoryPageEntity>> getCustomerBookings({int page = 1}) async {
    if (bookingsStatusCode != null) {
      return Either.left(ServerFailure('Sesi berakhir', bookingsStatusCode));
    }
    if (failAll) return Either.left(const ServerFailure('Gagal memuat riwayat'));
    if (emptyBookings) {
      return Either.right(const BookingHistoryPageEntity(items: [], page: 1, totalPage: 1));
    }
    return Either.right(
      BookingHistoryPageEntity(
        items: page == 1 ? sampleBookings : const [olderNoShow],
        page: page,
        totalPage: totalPages,
      ),
    );
  }

  @override
  Future<Either<Failure, BookingEntity>> getCustomerBookingDetail(String ticket) async {
    if (failDetail) return Either.left(const ServerFailure('Detail reservasi tidak ditemukan.'));
    final summary = sampleBookings.firstWhere((b) => b.bookingTicket == ticket);
    return Either.right(
      BookingEntity(
        id: summary.id,
        bookingTicket: summary.bookingTicket,
        customerName: 'Budi Detail',
        customerPhone: summary.customerPhone,
        custAddress: summary.custAddress,
        cityId: summary.cityId,
        vehicleType: summary.vehicleType,
        vehicleModel: summary.vehicleModel,
        vehiclePlat: summary.vehiclePlat,
        vehicleColor: summary.vehicleColor,
        workshopId: summary.workshopId,
        workshopName: summary.workshopName,
        bookingDate: summary.bookingDate,
        hour: summary.hour,
        referralSource: summary.referralSource,
        itemNames: const ['Retrofit BiLED Matrix Laser Pro', 'Garansi 24 Bulan'],
        subTotal: summary.subTotal,
        discountAmount: summary.discountAmount,
        totalAmount: summary.totalAmount,
        status: summary.status,
      ),
    );
  }

  @override
  Future<Either<Failure, List<GarageCategoryEntity>>> getCategories() async => Either.right(
        const [
          GarageCategoryEntity(id: 1, name: 'Headlight', slug: 'headlight'),
          GarageCategoryEntity(id: 5, name: 'Klakson', slug: 'horn'),
        ],
      );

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
    String? endDate,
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
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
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
  Future<Either<Failure, VoucherEntity>> claimVoucher(String code) async =>
      Either.left(const ServerFailure('Voucher tidak ditemukan'));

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
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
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
    getCategoriesUseCase: GetGarageCategoriesUseCase(repo),
    getCustomerBookingsUseCase: GetCustomerBookingsUseCase(repo),
  );
}

BookingDetailBloc _createDetailBloc(_StubGarageRepository repo) =>
    BookingDetailBloc(getDetailUseCase: GetCustomerBookingDetailUseCase(repo));

/// Garage screens need their screen BLoC plus a [BookingDetailBloc] (router does the same).
Widget _host<B extends StateStreamableSource<Object?>>(
  B bloc,
  _StubGarageRepository repo,
  Widget child,
) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MultiBlocProvider(
      providers: [
        BlocProvider<B>.value(value: bloc),
        BlocProvider<BookingDetailBloc>(create: (_) => _createDetailBloc(repo)),
      ],
      child: child,
    ),
  );
}

SpkListBloc _createSpkBloc(_StubGarageRepository repo) {
  return SpkListBloc(
    getCustomerBookingsUseCase: GetCustomerBookingsUseCase(repo),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('Garage Fase 3 — DataSource, Repository & BLoC Tests', () {
    test('GarageRemoteDataSourceImpl.getCustomerBookings parses booking list & handles errors',
        () async {
      final api = ApiClient.create(customBaseUrl: 'https://garage.test');
      // Real backend shape: response.Paginated → {data: [...], meta: {...}}.
      api.dio.httpClientAdapter = const _FakeJsonAdapter({
        'meta': {'page': 1, 'limit': 10, 'total_data': 11, 'total_page': 2},
        'data': [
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
      });
      final repo = GarageRepositoryImpl(GarageRemoteDataSourceImpl(api));
      final res = await repo.getCustomerBookings();
      res.fold(
        (f) => fail('Expected bookings list, got: ${f.message}'),
        (page) {
          expect(page.items.length, 1);
          expect(page.items.first.bookingTicket, 'BK-API-001');
          expect(page.items.first.bookingStatus, BookingStatus.confirmed);
          expect(page.hasMore, isTrue);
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
      expect(bloc.state.categories.map((c) => c.name), ['Headlight', 'Klakson']);

      bloc.add(const SelectGarageCategoryEvent(5));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredVariants.length, 1);
      expect(bloc.state.filteredVariants.first.productName, contains('Klakson'));

      bloc.add(const SelectGarageCategoryEvent(null));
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
      expect(GarageStatusHelper.label(BookingStatus.pending), 'Menunggu');
      expect(GarageStatusHelper.label(BookingStatus.confirmed), 'Dikonfirmasi');
      expect(GarageStatusHelper.label(BookingStatus.inProgress), 'Dikerjakan');
      expect(GarageStatusHelper.label(BookingStatus.completed), 'Selesai');
      expect(GarageStatusHelper.label(BookingStatus.cancelled), 'Dibatalkan');
      expect(GarageStatusHelper.label(BookingStatus.noShow), 'Tidak Hadir');
      expect(GarageStatusHelper.tone(BookingStatus.completed), NineTone.success);
      expect(GarageStatusHelper.tone(BookingStatus.noShow), NineTone.danger);
    });
  });

  group('Garage Fase 3 — Widget & Responsiveness Tests (360x640, 390x844, 768x1024)', () {
    const viewports = <String, Size>{
      'Small Phone 360x640': Size(360, 640),
      'Standard Phone 390x844': Size(390, 844),
      'Tablet 768x1024': Size(768, 1024),
    };

    for (final (entry, textScale) in [
      for (final entry in viewports.entries) ...[(entry, 1.0), (entry, 1.4)],
    ]) {
      testWidgets(
          'GarageLandingScreen renders cleanly without overflow on ${entry.key}, '
          '${textScale}x text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
          _host(bloc, repo, const GarageLandingScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Reservasi & Instalasi Resmi Nine'), findsOneWidget);
        expect(find.text('Mulai Booking Baru'), findsOneWidget);
        // Walk the lazily built list to the end so every section is laid out.
        for (final text in [
          'Pilihan Paket Bengkel',
          '#BK-SUR-202611',
          'Arcadia Daan Mogot',
          'Tanya Estimasi Biaya Servis',
        ]) {
          await tester.scrollUntilVisible(
            find.text(text),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(text), findsOneWidget);
        }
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
        _host(bloc, repo, const GarageLandingScreen()),
      );
      await tester.pumpAndSettle();

      // Open BookingDetailModal from active booking card
      await tester.scrollUntilVisible(
        find.text('#BK-SUR-202611'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('#BK-SUR-202611'));
      await tester.tap(find.text('#BK-SUR-202611'));
      await tester.pumpAndSettle();

      expect(find.text('Salin Nomor Tiket'), findsOneWidget);
      // Full detail from /customers/me/bookings/:ticket replaces the list summary.
      expect(find.text('Budi Detail'), findsOneWidget);
      expect(find.text('Ubah Jadwal'), findsOneWidget); // pending → reschedulable
      await tester.ensureVisible(find.text('Salin Nomor Tiket'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salin Nomor Tiket'));
      await tester.pumpAndSettle();
      expect(find.textContaining('disalin'), findsOneWidget);

      // Copy voucher code
      await tester.scrollUntilVisible(
        find.text('Salin'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Salin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salin'));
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
        _host(bloc, repo, const SpkListScreen()),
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

      // A guest is asked to sign in instead of shown the server's message.
      repo.bookingsStatusCode = 401;
      bloc.add(const LoadSpkListEvent());
      await tester.pumpAndSettle();
      expect(find.text('Masuk untuk Melihat Riwayat'), findsOneWidget);
      expect(find.text('Lacak Nomor Tiket SPK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReviewSectionWidget shows review countdown and hides unsaved E-SPK signature',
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
              ),
              onApplyVoucher: (_) {},
              onApplyVoucherCode: (_) {},
              onRemoveVoucher: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('03:00'), findsOneWidget);
      // F3-04: no signature pad until the backend can persist the E-SPK signature.
      expect(find.byType(NineSignaturePad), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Review Fase 3 fixes (F3-01..F3-10)', () {
    test('BookingStatus.fromRaw maps every backend status and owns the domain rules', () {
      const expected = {
        'pending': BookingStatus.pending,
        'confirmed': BookingStatus.confirmed,
        'checked_in': BookingStatus.confirmed,
        'in_progress': BookingStatus.inProgress,
        'completed': BookingStatus.completed,
        'cancelled': BookingStatus.cancelled,
        'no_show': BookingStatus.noShow,
        ' PENDING ': BookingStatus.pending,
        'weird': BookingStatus.unknown,
      };
      expected.forEach((raw, status) => expect(BookingStatus.fromRaw(raw), status, reason: raw));
      expect(BookingStatus.noShow.isActive, isFalse);
      expect(BookingStatus.inProgress.isActive, isTrue);
      expect(BookingStatus.inProgress.isReschedulable, isFalse);
      expect(BookingStatus.confirmed.isReschedulable, isTrue);
      expect(GarageStatusHelper.label(BookingStatus.unknown), 'Diproses');
      expect(GarageStatusHelper.tone(BookingStatus.pending), NineTone.warning);
    });

    test('DataSource parses booking detail & categories and rejects bad payloads', () async {
      final api = ApiClient.create(customBaseUrl: 'https://garage.test');
      final repo = GarageRepositoryImpl(GarageRemoteDataSourceImpl(api));

      api.dio.httpClientAdapter = const _FakeJsonAdapter({
        'data': {
          'id': 9,
          'booking_ticket': 'BK-DET-1',
          'workshop': {'id': 1, 'name': 'Nine Garage Surabaya', 'address': 'Jl. A'},
          'customer_name': 'Budi',
          'vehicle_plat': 'B 1 A',
          'vehicle_model': 'CR-V',
          'booking_date': '2026-12-20',
          'hour': '10:00',
          'status': 'completed',
          'sub_total': 500000,
          'discount_amount': 50000,
          'total_amount': 450000,
          'service_items': [
            {'service_id': 3, 'service_name': 'Pasang BiLED'},
          ],
        },
      });
      final detail = await repo.getCustomerBookingDetail('BK-DET-1');
      detail.fold((f) => fail(f.message), (b) {
        expect(b.customerName, 'Budi');
        expect(b.workshopName, 'Nine Garage Surabaya');
        expect(b.itemNames, ['Pasang BiLED']);
        expect(b.bookingStatus, BookingStatus.completed);
      });

      api.dio.httpClientAdapter = const _FakeJsonAdapter({'data': null});
      expect((await repo.getCustomerBookingDetail('X')).isLeft, isTrue);

      api.dio.httpClientAdapter = const _FakeJsonAdapter({
        'data': [
          {'id': 1, 'name': 'Headlight', 'slug': 'headlight'},
          {'id': '2', 'name': 'Klakson', 'slug': 'horn'},
          {'id': 0, 'name': '', 'slug': ''},
        ],
      });
      final categories = await repo.getCategories();
      categories.fold((f) => fail(f.message), (list) {
        expect(list.map((c) => c.id), [1, 2]);
      });

      api.dio.httpClientAdapter = const _FakeJsonAdapter({'message': 'x'}, statusCode: 500);
      expect((await repo.getCategories()).isLeft, isTrue);
    });

    test('SpkListBloc loads more pages and filters cancelled/no-show bookings', () async {
      final repo = _StubGarageRepository()..totalPages = 2;
      final bloc = _createSpkBloc(repo)..add(const LoadSpkListEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.hasMore, isTrue);

      bloc.add(const LoadMoreSpkListEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.allBookings.length, 4);
      expect(bloc.state.hasMore, isFalse);

      bloc.add(const LoadMoreSpkListEvent()); // no-op when no more pages
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.allBookings.length, 4);

      bloc.add(const SelectSpkFilterEvent(SpkStatusFilter.cancelled));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredBookings.single.bookingTicket, 'BK-OLD-202601');
      await bloc.close();
    });

    test('GarageLandingBloc: 401 on history asks for login; no-show is not active', () async {
      final repo = _StubGarageRepository()..bookingsStatusCode = 401;
      final bloc = _createLandingBloc(repo)..add(const LoadGarageLandingEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, GarageLandingStatus.loaded);
      expect(bloc.state.bookingsRequireLogin, isTrue);
      expect(bloc.state.errorMessage, isNull); // not a partial failure
      await bloc.close();

      final repo500 = _StubGarageRepository()..bookingsStatusCode = 500;
      final bloc500 = _createLandingBloc(repo500)..add(const LoadGarageLandingEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc500.state.bookingsRequireLogin, isFalse);
      expect(bloc500.state.errorMessage, isNotNull); // partial failure notice
      await bloc500.close();
    });

    testWidgets('Landing shows login CTA for guests and a partial-failure SnackBar', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final guestRepo = _StubGarageRepository()..bookingsStatusCode = 401;
      final guest = _createLandingBloc(guestRepo)..add(const LoadGarageLandingEvent());
      addTearDown(guest.close);
      await tester.pumpWidget(_host(guest, guestRepo, const GarageLandingScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Masuk untuk melihat booking & E-SPK Anda.'), findsOneWidget);
      expect(find.text('#BK-SUR-202611'), findsNothing);

      final partialRepo = _StubGarageRepository()..bookingsStatusCode = 500;
      final partial = _createLandingBloc(partialRepo);
      addTearDown(partial.close);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_host(partial, partialRepo, const GarageLandingScreen()));
      partial.add(const LoadGarageLandingEvent()); // like the router: load after subscribe
      await tester.pumpAndSettle();
      expect(find.text('Sebagian informasi bengkel belum dapat dimuat.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Detail modal on 360x640: completed booking has no reschedule; detail error shown',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _StubGarageRepository()..failDetail = true;
      final bloc = _createSpkBloc(repo)..add(const LoadSpkListEvent());
      addTearDown(bloc.close);
      await tester.pumpWidget(_host(bloc, repo, const SpkListScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Selesai').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('#BK-JKT-202610'));
      await tester.pumpAndSettle();

      expect(find.text('Detail reservasi tidak ditemukan.'), findsOneWidget);
      expect(find.text('Ubah Jadwal'), findsNothing); // completed
      expect(find.text('Salin Nomor Tiket'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
