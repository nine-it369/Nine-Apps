import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/garage/data/datasources/garage_sse_datasource.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_availability_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_history_page_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_addon_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_variant_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/garage_category_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/package_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/regency_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/service_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/variant_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/workshop_entity.dart';
import 'package:nine_apps/features/garage/domain/repositories/i_garage_repository.dart';
import 'package:nine_apps/features/garage/domain/usecases/cancel_preview_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_availability_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_booking_by_ticket_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_packages_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_services_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_variants_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_vouchers_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_workshops_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/preview_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/search_regencies_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/submit_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/update_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/claim_voucher_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/validate_voucher_usecase.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_bloc.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_event.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_state.dart';
import 'package:nine_apps/features/garage/presentation/screens/ticket_lookup_screen.dart';
import 'package:nine_apps/features/garage/presentation/widgets/dialogs/package_child_variant_sheet.dart';

class _ControllableSseDataSource implements IGarageSseDataSource {
  final controller = StreamController<BookingSseEvent>.broadcast();
  bool unsubscribed = false;

  void emitUpdate() {
    controller.add(const BookingSseEvent(eventType: 'availability_updated', workshopId: 1));
  }

  @override
  Stream<BookingSseEvent> subscribeToUpdates({
    required int workshopId,
    required String bookingDate,
  }) => controller.stream;

  @override
  void unsubscribe() {
    unsubscribed = true;
  }

  void dispose() {
    unawaited(controller.close());
  }
}

class _ConfigurableGarageRepository implements IGarageRepository {
  bool failWorkshops = false;
  bool failRegencies = false;
  bool failAvailability = false;
  bool failPreview = false;
  bool failVoucherValidation = false;
  bool voucherValid = true;
  bool failSubmit = false;
  bool failLookup = false;

  bool cancelPreviewCalled = false;
  bool updateCalled = false;

  @override
  Future<Either<Failure, List<WorkshopEntity>>> getWorkshops() async {
    if (failWorkshops) return Either.left(const ServerFailure('Gagal memuat cabang'));
    return Either.right(const [
      WorkshopEntity(
        id: 1,
        name: 'Arcadia Daan Mogot',
        code: 'TGR',
        address: 'Ruko Jl. Arcadia',
        city: 'Tangerang',
      ),
      WorkshopEntity(
        id: 2,
        name: 'Nine Garage Bekasi',
        code: 'BKS',
        address: 'Jl. Ahmad Yani',
        city: 'Bekasi',
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<ServiceEntity>>> getServices({String? vehicleType}) async {
    return Either.right(const [
      ServiceEntity(
        id: 1,
        name: 'Jasa Single Biled',
        shortDesc: 'Pemasangan Biled',
        vehicleType: 'car',
        isEv: false,
        estimatedMinutes: 120,
        requiredTechnicians: 1,
        warrantyMonths: 3,
        price: 1200000,
        nowPrice: 600000,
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
    return Either.right(const [
      PackageEntity(
        id: 10,
        name: 'Q2 PRO - SET',
        description: 'Paket Lampu',
        price: 950000,
        nowPrice: 620000,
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
    return Either.right(const [
      VariantEntity(
        id: 100,
        productId: 1,
        productName: 'Luximos Bi-LED',
        name: 'PB1 55W',
        price: 1500000,
        nowPrice: 1200000,
        discPrice: 1200000,
        installationPrice: 300000,
        installationPricePromo: 200000,
        stock: 5,
        children: [
          VariantEntity(
            id: 101,
            productId: 1,
            productName: 'Shroud',
            name: 'Shroud BMW',
            price: 150000,
            nowPrice: 150000,
            stock: 4,
          ),
          VariantEntity(
            id: 102,
            productId: 1,
            productName: 'Shroud',
            name: 'Shroud Habis',
            price: 150000,
            nowPrice: 150000,
            stock: 0,
          ),
        ],
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<RegencyEntity>>> searchRegencies(String query) async {
    if (failRegencies) return Either.left(const ServerFailure('Gagal cari kota'));
    return Either.right(const [
      RegencyEntity(id: 156, name: 'KOTA ADM. JAKARTA PUSAT', provinceId: 11),
    ]);
  }

  @override
  Future<Either<Failure, List<BookingAvailabilityEntity>>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? endDate,
    String? excludeTicket,
  }) async {
    if (failAvailability) {
      return Either.left(const ServerFailure('Gagal memuat jadwal'));
    }
    return Either.right(const [
      BookingAvailabilityEntity(hour: '10:00', status: 'available', remainingCapacity: 2),
      BookingAvailabilityEntity(hour: '11:00', status: 'available', remainingCapacity: 2),
      BookingAvailabilityEntity(hour: '12:00', status: 'full', remainingCapacity: 0),
    ]);
  }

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
  }) async {
    if (failPreview) return Either.left(const ServerFailure('Slot sudah dikunci pengguna lain'));
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  }) async {
    cancelPreviewCalled = true;
    return Either.right(null);
  }

  @override
  Future<Either<Failure, List<VoucherEntity>>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  }) async {
    return Either.right(const [
      VoucherEntity(id: 1, code: 'GOLDENHOUR', name: 'Golden Hour', discountCar: 200000),
    ]);
  }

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
  }) async {
    if (failVoucherValidation) {
      return Either.left(const ServerFailure('Gagal validasi voucher'));
    }
    if (!voucherValid) {
      return Either.right(
        const VoucherValidationResultEntity(
          valid: false,
          discountAmount: 0,
          reason: 'Minimal transaksi belum terpenuhi',
        ),
      );
    }
    return Either.right(const VoucherValidationResultEntity(valid: true, discountAmount: 200000));
  }

  @override
  Future<Either<Failure, BookingEntity>> submitBooking(BookingEntity booking) async {
    if (failSubmit) return Either.left(const ServerFailure('Gagal membuat booking'));
    return Either.right(booking);
  }

  @override
  Future<Either<Failure, BookingEntity>> updateBooking(String ticket, BookingEntity booking) async {
    updateCalled = true;
    if (failSubmit) return Either.left(const ServerFailure('Gagal update booking'));
    return Either.right(booking);
  }

  @override
  Future<Either<Failure, BookingEntity>> getBookingByTicket(String ticket) async {
    if (failLookup) return Either.left(const ServerFailure('Tiket tidak ditemukan'));
    return Either.right(
      BookingEntity(
        id: 77,
        bookingTicket: ticket,
        customerName: 'Budi Santoso',
        customerPhone: '081234567890',
        customerEmail: 'budi@nine.id',
        custAddress: 'Jl. Kebon Jeruk No 12',
        cityId: 156,
        cityName: 'Jakarta Pusat',
        vehicleType: 'car',
        vehicleModel: 'Toyota Innova Zenix',
        vehiclePlat: 'B 1234 NNE',
        vehicleColor: 'Hitam',
        workshopId: 1,
        bookingDate: '2026-12-20',
        hour: '10:00',
        referralSource: 'Instagram',
        serviceIds: const [1],
        itemNames: const ['Jasa Single Biled'],
        subTotal: 600000,
        totalAmount: 600000,
        status: 'confirmed',
      ),
    );
  }

  @override
  Future<Either<Failure, BookingHistoryPageEntity>> getCustomerBookings({int page = 1}) async {
    if (failLookup) return Either.left(const ServerFailure('Gagal memuat SPK'));
    return Either.right(const BookingHistoryPageEntity(items: [], page: 1, totalPage: 1));
  }

  @override
  Future<Either<Failure, BookingEntity>> getCustomerBookingDetail(String ticket) async =>
      Either.left(const ServerFailure('Detail tidak tersedia'));

  @override
  Future<Either<Failure, List<GarageCategoryEntity>>> getCategories() async =>
      Either.right(const []);
}

BookingBloc _createBloc(_ConfigurableGarageRepository repo, _ControllableSseDataSource sse) {
  return BookingBloc(
    getWorkshopsUseCase: GetWorkshopsUseCase(repo),
    getServicesUseCase: GetServicesUseCase(repo),
    getPackagesUseCase: GetPackagesUseCase(repo),
    getVariantsUseCase: GetVariantsUseCase(repo),
    searchRegenciesUseCase: SearchRegenciesUseCase(repo),
    getAvailabilityUseCase: GetAvailabilityUseCase(repo),
    previewBookingUseCase: PreviewBookingUseCase(repo),
    cancelPreviewBookingUseCase: CancelPreviewBookingUseCase(repo),
    getVouchersUseCase: GetVouchersUseCase(repo),
    claimVoucherUseCase: ClaimVoucherUseCase(repo),
    validateVoucherUseCase: ValidateVoucherUseCase(repo),
    submitBookingUseCase: SubmitBookingUseCase(repo),
    updateBookingUseCase: UpdateBookingUseCase(repo),
    getBookingByTicketUseCase: GetBookingByTicketUseCase(repo),
    sseDataSource: sse,
  );
}

void main() {
  group('PackageChildVariantSheet widget tests', () {
    const pkg = PackageEntity(
      id: 10,
      name: 'Q2 PRO - SET',
      description: 'Paket Lampu',
      price: 950000,
      nowPrice: 620000,
    );
    const parentVariant = VariantEntity(
      id: 100,
      productId: 1,
      productName: 'Luximos',
      name: 'Bi-LED Set',
      price: 1200000,
      nowPrice: 1200000,
      children: [
        VariantEntity(
          id: 101,
          productId: 1,
          productName: 'Shroud',
          name: 'BMW Sport',
          price: 150000,
          nowPrice: 150000,
          stock: 3,
        ),
        VariantEntity(
          id: 102,
          productId: 1,
          productName: 'Shroud',
          name: 'GT Out Of Stock',
          price: 150000,
          nowPrice: 150000,
          stock: 0,
        ),
      ],
    );

    testWidgets('shows empty state when no parent variants have children', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PackageChildVariantSheet(
              package: pkg,
              allVariants: const [],
              initialSelections: const {},
              onSave: (_) {},
            ),
          ),
        ),
      );
      expect(
        find.text('Tidak ada sub-varian yang perlu dikonfigurasi untuk paket ini.'),
        findsOneWidget,
      );
    });

    testWidgets('opens via static show(), selects in-stock child, ignores out-of-stock, saves', (
      tester,
    ) async {
      Map<int, int>? savedResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    PackageChildVariantSheet.show(
                      context: context,
                      package: pkg,
                      allVariants: const [parentVariant],
                      initialSelections: const {},
                      onSave: (res) => savedResult = res,
                    ),
                  );
                },
                child: const Text('Buka Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Kustomisasi Sub-Varian'), findsOneWidget);
      expect(find.text('Wajib'), findsOneWidget);
      expect(find.text('(Habis)'), findsOneWidget);

      // Tapping out-of-stock child does nothing
      await tester.tap(find.textContaining('GT Out Of Stock'));
      await tester.pump();

      // Tapping in-stock child selects it
      await tester.tap(find.textContaining('BMW Sport'));
      await tester.pump();

      // Save closes sheet and invokes callback
      await tester.tap(find.text('Simpan Pilihan Sub-Varian'));
      await tester.pumpAndSettle();

      expect(savedResult, {100: 101});
    });

    testWidgets('close icon dismisses PackageChildVariantSheet without saving', (tester) async {
      var saved = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    PackageChildVariantSheet.show(
                      context: context,
                      package: pkg,
                      allVariants: const [parentVariant],
                      initialSelections: const {100: 101},
                      onSave: (_) => saved = true,
                    ),
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(saved, isFalse);
    });
  });

  group('TicketLookupScreen widget tests', () {
    late _ConfigurableGarageRepository repo;

    setUp(() {
      repo = _ConfigurableGarageRepository();
      sl.allowReassignment = true;
      sl.registerLazySingleton<GetBookingByTicketUseCase>(() => GetBookingByTicketUseCase(repo));
    });

    testWidgets('validates empty ticket and renders error on failed lookup', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const TicketLookupScreen()),
      );

      await tester.tap(find.text('Cari Tiket SPK'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan nomor tiket SPK Anda terlebih dahulu.'), findsOneWidget);

      repo.failLookup = true;
      await tester.enterText(find.byType(TextField), 'TGR-NOT-FOUND');
      await tester.tap(find.text('Cari Tiket SPK'));
      await tester.pumpAndSettle();

      expect(find.text('Tiket tidak ditemukan'), findsOneWidget);
    });

    testWidgets('loads initialTicket and displays QR and booking summary', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TicketLookupScreen(initialTicket: 'TGR-20261220-001'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TGR-20261220-001'), findsNWidgets(2));
      expect(find.text('CONFIRMED'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Toyota Innova Zenix (B 1234 NNE)'), findsOneWidget);
      expect(find.text('Jasa Single Biled'), findsOneWidget);
      expect(find.text('Ubah Jadwal Reservasi'), findsOneWidget);
    });
  });

  group('BookingBloc extended coverage & BookingEvent props', () {
    test('all BookingEvent subclasses expose expected props', () {
      const reg = RegencyEntity(id: 1, name: 'Jakarta', provinceId: 1);
      const svc = ServiceEntity(
        id: 1,
        name: 'Svc',
        shortDesc: 'Desc',
        vehicleType: 'car',
        isEv: false,
        estimatedMinutes: 60,
        requiredTechnicians: 1,
        warrantyMonths: 1,
        price: 100000,
        nowPrice: 100000,
      );
      const pkg = PackageEntity(
        id: 2,
        name: 'Pkg',
        description: 'D',
        price: 200000,
        nowPrice: 200000,
      );
      const variant = VariantEntity(
        id: 3,
        productId: 1,
        productName: 'P',
        name: 'V',
        price: 300000,
        nowPrice: 300000,
      );
      const ws = WorkshopEntity(id: 1, name: 'W', code: 'W', address: 'A', city: 'C');
      const voucher = VoucherEntity(id: 1, code: 'V1', name: 'V');
      final dt = DateTime(2026, 12, 20);

      expect(const InitBookingEvent(packageId: 1), equals(const InitBookingEvent(packageId: 1)));
      expect(const GoToStepEvent(2), equals(const GoToStepEvent(2)));
      expect(NextStepEvent().props, isEmpty);
      expect(PrevStepEvent().props, isEmpty);
      expect(const UpdateContactEvent(name: 'A'), equals(const UpdateContactEvent(name: 'A')));
      expect(const SearchRegencyEvent('Jak'), equals(const SearchRegencyEvent('Jak')));
      expect(const SelectRegencyEvent(reg), equals(const SelectRegencyEvent(reg)));
      expect(const UpdateVehicleEvent(model: 'X'), equals(const UpdateVehicleEvent(model: 'X')));
      expect(
        const ToggleServiceSelectionEvent(svc),
        equals(const ToggleServiceSelectionEvent(svc)),
      );
      expect(
        const TogglePackageSelectionEvent(pkg),
        equals(const TogglePackageSelectionEvent(pkg)),
      );
      expect(
        const ToggleVariantSelectionEvent(variant: variant, withInstallation: true),
        equals(const ToggleVariantSelectionEvent(variant: variant, withInstallation: true)),
      );
      expect(
        const SelectPackageChildEvent(packageId: 2, parentVariantId: 3, childVariantId: 4),
        equals(const SelectPackageChildEvent(packageId: 2, parentVariantId: 3, childVariantId: 4)),
      );
      expect(const ToggleApplyDiscountEvent(false), equals(const ToggleApplyDiscountEvent(false)));
      expect(const SelectWorkshopEvent(ws), equals(const SelectWorkshopEvent(ws)));
      expect(SelectDateEvent(dt), equals(SelectDateEvent(dt)));
      expect(const SelectTimeSlotEvent('10:00'), equals(const SelectTimeSlotEvent('10:00')));
      expect(const ApplyVoucherEvent(voucher), equals(const ApplyVoucherEvent(voucher)));
      expect(const ApplyVoucherCodeEvent('V1'), equals(const ApplyVoucherCodeEvent('V1')));
      expect(RemoveVoucherEvent().props, isEmpty);
      expect(TickReviewTimerEvent().props, isEmpty);
      expect(SubmitBookingEvent().props, isEmpty);
      expect(const LoadBookingForEditEvent('T1'), equals(const LoadBookingForEditEvent('T1')));
      expect(BookingSseUpdateReceivedEvent().props, isEmpty);
    });

    test(
      'covers init failure, regency edge cases, vehicle reload, variants, packages, workshops, SSE, vouchers, timer, and edit mode',
      () async {
        final repo = _ConfigurableGarageRepository();
        final sse = _ControllableSseDataSource();

        // 1. Init failure path
        repo.failWorkshops = true;
        final failBloc = _createBloc(repo, sse)..add(InitBookingEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(failBloc.state.errorMessage, 'Gagal memuat cabang');
        await failBloc.close();

        // 2. Full extended flow
        repo.failWorkshops = false;
        final bloc = _createBloc(repo, sse)..add(InitBookingEvent());
        await Future.delayed(const Duration(milliseconds: 50));

        // SearchRegency short query + failure
        bloc.add(const SearchRegencyEvent('a'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.regencyResults, isEmpty);

        repo.failRegencies = true;
        bloc.add(const SearchRegencyEvent('Jakarta'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.regencyResults, isEmpty);
        repo.failRegencies = false;

        // Fill contact + regency
        bloc
          ..add(
            const UpdateContactEvent(
              name: 'Budi',
              phone: '081234567890',
              email: 'budi@nine.id',
              address: 'Jl. Merdeka 1',
              notes: 'Lampu redup',
            ),
          )
          ..add(const SearchRegencyEvent('Jakarta'));
        await Future.delayed(const Duration(milliseconds: 20));
        bloc.add(SelectRegencyEvent(bloc.state.regencyResults.first));

        // UpdateVehicle changing type/isEv reloads services & variants
        bloc.add(
          const UpdateVehicleEvent(
            vehicleType: 'motorcycle',
            isEv: true,
            model: 'Alva Cervo',
            plat: 'B 9999 EV',
            color: 'Putih',
          ),
        );
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.vehicleType, 'motorcycle');
        expect(bloc.state.isEv, isTrue);

        // Toggle service on & off, then on
        final service = bloc.state.availableServices.first;
        bloc
          ..add(ToggleServiceSelectionEvent(service))
          ..add(ToggleServiceSelectionEvent(service))
          ..add(ToggleServiceSelectionEvent(service));

        // Toggle package on, select child, then toggle package off & back on
        final pkg = bloc.state.availablePackages.first;
        bloc
          ..add(TogglePackageSelectionEvent(pkg))
          ..add(
            const SelectPackageChildEvent(packageId: 10, parentVariantId: 100, childVariantId: 101),
          );
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedPackageChildren[10]?[100], 101);
        bloc.add(TogglePackageSelectionEvent(pkg));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedPackages, isEmpty);

        // Toggle variant with installation on & off
        final variant = bloc.state.availableVariants.first;
        final beforeCount = bloc.state.selectedVariants.length;
        bloc.add(ToggleVariantSelectionEvent(variant: variant, withInstallation: true));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedVariants.length, beforeCount + 1);
        bloc.add(ToggleVariantSelectionEvent(variant: variant, withInstallation: true));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedVariants.length, beforeCount);

        // Toggle discount flag
        bloc.add(const ToggleApplyDiscountEvent(false));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.applyDiscount, isFalse);

        // Select second workshop + test availability failure + SSE update
        repo.failAvailability = true;
        bloc.add(SelectWorkshopEvent(bloc.state.workshops[1]));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.errorMessage, 'Gagal memuat jadwal');

        repo.failAvailability = false;
        bloc.add(SelectWorkshopEvent(bloc.state.workshops.first));
        await Future.delayed(const Duration(milliseconds: 30));

        // Trigger SSE update event
        sse.emitUpdate();
        await Future.delayed(const Duration(milliseconds: 30));

        // SelectTimeSlot conflict (12:00 is full) & valid (10:00)
        bloc.add(const SelectTimeSlotEvent('12:00'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.slotConflict, isNotNull);

        bloc.add(const SelectTimeSlotEvent('10:00'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedHour, '10:00');
        expect(bloc.state.slotConflict, isNull);

        // GoToStep(4) then NextStep with preview failure, then success
        bloc.add(const GoToStepEvent(4));
        await Future.delayed(const Duration(milliseconds: 20));
        repo.failPreview = true;
        bloc.add(NextStepEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.currentStep, 4);
        expect(bloc.state.errorMessage, contains('dikunci'));

        repo.failPreview = false;
        bloc.add(NextStepEvent());
        await Future.delayed(const Duration(milliseconds: 40));
        expect(bloc.state.currentStep, 5);

        // Voucher code not found, invalid voucher, failure voucher, valid voucher, remove voucher
        bloc.add(const ApplyVoucherCodeEvent('UNKNOWN'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.errorMessage, 'Voucher tidak ditemukan');

        repo.voucherValid = false;
        bloc.add(const ApplyVoucherCodeEvent('GOLDENHOUR'));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.errorMessage, 'Minimal transaksi belum terpenuhi');

        repo.failVoucherValidation = true;
        bloc.add(ApplyVoucherEvent(bloc.state.availableVouchers.first));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.errorMessage, 'Gagal validasi voucher');

        repo
          ..failVoucherValidation = false
          ..voucherValid = true;
        bloc.add(const ApplyVoucherCodeEvent('GOLDENHOUR'));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.voucherDiscount, 200000);

        bloc.add(RemoveVoucherEvent());
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.appliedVoucher, isNull);

        // TickReviewTimer decrements
        final beforeTick = bloc.state.reviewSecondsRemaining;
        bloc.add(TickReviewTimerEvent());
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.reviewSecondsRemaining, lessThan(beforeTick));

        // PrevStep from step 5 releases lock
        bloc.add(PrevStepEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(repo.cancelPreviewCalled, isTrue);
        expect(bloc.state.currentStep, 4);

        // TickReviewTimer while not on step 5 stops timer safely
        bloc.add(TickReviewTimerEvent());
        await Future.delayed(const Duration(milliseconds: 20));

        // GoToStep(5) -> GoToStep(3) releases lock too
        bloc.add(const GoToStepEvent(5));
        await Future.delayed(const Duration(milliseconds: 40));
        expect(bloc.state.currentStep, 5);
        bloc.add(const GoToStepEvent(3));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.currentStep, 3);

        // LoadBookingForEdit failure then success + edit submit (failure & success)
        repo.failLookup = true;
        bloc.add(const LoadBookingForEditEvent('TGR-BAD'));
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.errorMessage, 'Tiket tidak ditemukan');

        repo.failLookup = false;
        bloc.add(const LoadBookingForEditEvent('TGR-EDIT-1'));
        await Future.delayed(const Duration(milliseconds: 40));
        expect(bloc.state.isEditing, isTrue);
        expect(bloc.state.editingTicket, 'TGR-EDIT-1');

        repo.failSubmit = true;
        bloc.add(SubmitBookingEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.submissionStatus, BookingSubmissionStatus.failure);

        repo.failSubmit = false;
        bloc.add(SubmitBookingEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(repo.updateCalled, isTrue);
        expect(bloc.state.submissionStatus, BookingSubmissionStatus.success);

        // Incomplete submit validation error on fresh bloc
        final emptyBloc = _createBloc(repo, sse)..add(SubmitBookingEvent());
        await Future.delayed(const Duration(milliseconds: 20));
        expect(emptyBloc.state.errorMessage, contains('lengkapi'));
        await emptyBloc.close();

        await bloc.close();
        sse.dispose();
      },
    );
  });
}
