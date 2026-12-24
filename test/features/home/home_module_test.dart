import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/router/route_names.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/auth/domain/entities/user_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/home/data/datasources/home_data_source.dart';
import 'package:nine_apps/features/home/data/models/home_models.dart';
import 'package:nine_apps/features/home/data/repositories/home_repository_impl.dart';
import 'package:nine_apps/features/home/domain/entities/driveclub_entity.dart';
import 'package:nine_apps/features/home/domain/entities/global_search_entity.dart';
import 'package:nine_apps/features/home/domain/entities/home_cockpit_entity.dart';
import 'package:nine_apps/features/home/domain/usecases/home_usecases.dart';
import 'package:nine_apps/features/home/presentation/blocs/driveclub_bloc.dart';
import 'package:nine_apps/features/home/presentation/blocs/driveclub_event.dart';
import 'package:nine_apps/features/home/presentation/blocs/driveclub_state.dart';
import 'package:nine_apps/features/home/presentation/blocs/global_search_bloc.dart';
import 'package:nine_apps/features/home/presentation/blocs/global_search_event.dart';
import 'package:nine_apps/features/home/presentation/blocs/global_search_state.dart';
import 'package:nine_apps/features/home/presentation/blocs/home_bloc.dart';
import 'package:nine_apps/features/home/presentation/blocs/home_event.dart';
import 'package:nine_apps/features/home/presentation/blocs/home_state.dart';
import 'package:nine_apps/features/home/presentation/screens/driveclub_leaderboard_screen.dart';
import 'package:nine_apps/features/home/presentation/screens/home_screen.dart';
import 'package:nine_apps/features/home/presentation/screens/home_search_screen.dart';
import 'package:nine_apps/features/home/presentation/utils/home_formatters.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/repositories/i_mall_repository.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_address_entity.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_order_summary_entity.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:nine_apps/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_event.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_state.dart';
import 'package:nine_apps/features/smart_lighting/data/datasources/led_ble_datasource.dart';
import 'package:nine_apps/features/smart_lighting/data/repositories/smart_lighting_repository_impl.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/connect_led_device_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/send_led_color_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/smart_lamp_commands_usecases.dart';
import 'package:nine_apps/features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';

class _FailingHomeDataSource implements IHomeDataSource {
  @override
  Future<HomeCockpitSummaryModel> fetchHomeCockpit({String? vehicleId}) async =>
      throw Exception('SQLSTATE[08006] connection refused');

  @override
  Future<HomeGpsSnapshotModel> refreshGpsSnapshot(String vehicleId) async =>
      throw Exception('SocketException: timeout');

  @override
  Future<GlobalSearchCatalogModel> fetchSearchCatalog() async =>
      throw Exception('FormatException: corrupt json');

  @override
  Future<DriveClubLeaderboardModel> fetchDriveClubLeaderboard() async =>
      throw Exception('Internal server error 500');
}

class _StubProfileRepository implements IProfileRepository {
  @override
  Future<Either<Failure, UserEntity>> getProfile() async => Either.right(
    const UserEntity(
      id: 1,
      name: 'Aditya Pratama',
      phone: '081234567890',
      email: 'aditya@nine.id',
      referralCode: 'AP-NINE99',
      nineKoinBalance: 2450,
      isVerified: true,
    ),
  );

  @override
  Future<Either<Failure, UserEntity>> updateProfile({required String name, String? email}) async =>
      getProfile();

  @override
  Future<Either<Failure, void>> changePassword({
    required String newPassword,
  }) async => Either.right(null);

  @override
  Future<Either<Failure, List<VoucherEntity>>> getCustomerVouchers() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<CustomerAddressEntity>>> getAddresses() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<CustomerOrderSummaryEntity>>> getOrders() async =>
      Either.right(const []);
}

class _StubMallRepository implements IMallRepository {
  final List<MallProductEntity> products;

  _StubMallRepository([this.products = const []]);

  @override
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) async =>
      Either.right(MallCatalogPage(items: products, total: products.length));

  @override
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, MallProductEntity>> getVariantDetail(
    int id, {
    int? warehouseId,
  }) async =>
      Either.left(const ServerFailure('Not stubbed'));

  @override
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallVideoEntity>>> getVideos() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallProductReviewEntity>>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) async =>
      Either.right(const []);

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> createOrderAndPayment(
    MallCheckoutRequest request,
  ) async =>
      Either.left(const ServerFailure('Not stubbed'));

  @override
  Future<Either<Failure, List<MallPaymentMethodEntity>>> getPaymentMethods() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, MallOrderPreviewEntity>> previewOrder(MallCheckoutRequest request) async =>
      Either.left(const ServerFailure('Not stubbed'));

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> getPayment(String orderNumber) async =>
      Either.left(const ServerFailure('Not stubbed'));

  @override
  Stream<MallPaymentStatus> watchPaymentStatus(String orderNumber) => const Stream.empty();

  @override
  void stopWatchingPayment() {}

  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(
    String awbOrOrderNumber,
  ) async =>
      Either.left(const ServerFailure('Not stubbed'));
}

SmartLightingBloc _createSmartLightingBloc() {
  final repo = SmartLightingRepositoryImpl(SimulatedLedBleDataSourceImpl());
  return SmartLightingBloc(
    scanDevicesUseCase: ScanLedDevicesUseCase(repo),
    connectDeviceUseCase: ConnectLedDeviceUseCase(repo),
    sendPowerUseCase: SendLampPowerUseCase(repo),
    sendColorUseCase: SendLedColorUseCase(repo),
    sendModeUseCase: SendLampModeUseCase(repo),
    sendRunningTextUseCase: SendRunningTextUseCase(repo),
    sendSettingUseCase: SendLampSettingUseCase(repo),
    repository: repo,
  );
}

ProfileBloc _createProfileBloc() {
  final repo = _StubProfileRepository();
  return ProfileBloc(
    getProfileUseCase: GetProfileUseCase(repo),
    updateProfileUseCase: UpdateProfileUseCase(repo),
    changePasswordUseCase: ChangePasswordUseCase(repo),
    getCustomerVouchersUseCase: GetCustomerVouchersUseCase(repo),
    getAddressesUseCase: GetAddressesUseCase(repo),
    getOrdersUseCase: GetOrdersUseCase(repo),
  );
}

MallBloc _createMallBloc([List<MallProductEntity> products = const []]) {
  final repo = _StubMallRepository(products);
  return MallBloc(
    getMallHomeDataUseCase: GetMallHomeDataUseCase(repo),
    trackMallShipmentUseCase: TrackMallShipmentUseCase(repo),
  );
}

/// Demo data for the first cockpit load, then fails when switching vehicle.
class _VehicleSwitchFailsDataSource extends HomeDemoDataSource {
  _VehicleSwitchFailsDataSource({super.now});

  @override
  Future<HomeCockpitSummaryModel> fetchHomeCockpit({String? vehicleId}) {
    if (vehicleId != null) {
      return Future.error(Exception('SocketException: Connection reset by peer'));
    }
    return super.fetchHomeCockpit();
  }
}

HomeBloc _createHomeBloc(IHomeDataSource dataSource) {
  final repo = HomeRepositoryImpl(dataSource);
  return HomeBloc(
    getHomeCockpitUseCase: GetHomeCockpitUseCase(repo),
    refreshHomeGpsUseCase: RefreshHomeGpsUseCase(repo),
  );
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required HomeBloc homeBloc,
  required ProfileBloc profileBloc,
  required MallBloc mallBloc,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  final ledBloc = _createSmartLightingBloc();
  addTearDown(() async {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await homeBloc.close();
    await profileBloc.close();
    await mallBloc.close();
    await ledBloc.close();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: homeBloc),
          BlocProvider.value(value: profileBloc),
          BlocProvider.value(value: mallBloc),
          BlocProvider.value(value: ledBloc),
        ],
        child: const HomeScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final fixedNow = DateTime(2026, 12, 10, 14, 30);

  group('Home Formatters & DTO Models', () {
    test('HomeFormatters formats km, points, storage, relative time, and season days', () {
      expect(HomeFormatters.formatKm(14820), '14.820 km');
      expect(HomeFormatters.formatPoints(2450), '2.450 Poin');
      expect(HomeFormatters.formatStorage(86.4, 128), '86,4 GB / 128 GB');
      expect(HomeFormatters.formatStoragePercent(0.675), '68% Terpakai');

      expect(
        HomeFormatters.formatRelativeUpdate(
          fixedNow.subtract(const Duration(seconds: 2)),
          now: fixedNow,
        ),
        'Diperbarui baru saja',
      );
      expect(
        HomeFormatters.formatRelativeUpdate(
          fixedNow.subtract(const Duration(seconds: 25)),
          now: fixedNow,
        ),
        'Diperbarui 25 dtk lalu',
      );
      expect(
        HomeFormatters.formatRelativeUpdate(
          fixedNow.subtract(const Duration(minutes: 4)),
          now: fixedNow,
        ),
        'Diperbarui 4 mnt lalu',
      );
      expect(
        HomeFormatters.formatRelativeUpdate(
          fixedNow.subtract(const Duration(hours: 2)),
          now: fixedNow,
        ),
        'Diperbarui 2 jam lalu',
      );
      expect(
        HomeFormatters.formatSeasonRemainingDays(
          fixedNow.add(const Duration(days: 10, hours: 3)),
          now: fixedNow,
        ),
        '10 Hari Lagi',
      );
      expect(
        HomeFormatters.formatSeasonRemainingDays(
          fixedNow.add(const Duration(hours: 5)),
          now: fixedNow,
        ),
        'Hari Terakhir',
      );
    });

    test('HomeDemoDataSource passes vehicleId through and parses typed DTOs', () async {
      final ds = HomeDemoDataSource(now: () => fixedNow);
      final cockpit = (await ds.fetchHomeCockpit(vehicleId: 'veh-zenix-8888')).toEntity();
      expect(cockpit.activeVehicleId, 'veh-zenix-8888');
      expect(cockpit.activeVehicle?.name, 'Toyota Innova Zenix');
      expect(cockpit.gpsSnapshot.speedKmh, 42);
      expect(cockpit.dashcamSnapshot.storageRatio, closeTo(0.675, 0.001));

      final search = (await ds.fetchSearchCatalog()).toEntity();
      expect(search.popularQueries, contains('BiLED Matrix'));
      expect(search.items.length, greaterThanOrEqualTo(6));

      final dc = (await ds.fetchDriveClubLeaderboard()).toEntity();
      expect(dc.mobilEntries.length, 10);
      expect(dc.motorEntries.length, 10);
      expect(dc.currentUserMobil.rank, 14);
      expect(dc.currentUserMotor.rank, 18);
    });

    test(
      'HomeRepositoryImpl sanitizes technical exceptions into friendly Indonesian text',
      () async {
        final repo = HomeRepositoryImpl(_FailingHomeDataSource());

        final cockpitRes = await repo.getHomeCockpit();
        cockpitRes.fold((f) {
          expect(f.message, isNot(contains('SQLSTATE')));
          expect(f.message, contains('kokpit'));
        }, (_) => fail('Expected failure'));

        final gpsRes = await repo.refreshGpsSnapshot('veh-1');
        gpsRes.fold(
          (f) => expect(f.message, isNot(contains('SocketException'))),
          (_) => fail('Expected failure'),
        );

        final searchRes = await repo.getSearchCatalog();
        searchRes.fold(
          (f) => expect(f.message, isNot(contains('FormatException'))),
          (_) => fail('Expected failure'),
        );

        final dcRes = await repo.getDriveClubLeaderboard();
        dcRes.fold(
          (f) => expect(f.message, isNot(contains('500'))),
          (_) => fail('Expected failure'),
        );
      },
    );
  });

  group('HomeBloc, GlobalSearchBloc & DriveClubBloc tests', () {
    test(
      'HomeBloc loads cockpit, switches vehicle to empty IoT, toggles hero, refreshes GPS & dashcam',
      () async {
        final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
        final bloc = HomeBloc(
          getHomeCockpitUseCase: GetHomeCockpitUseCase(repo),
          refreshHomeGpsUseCase: RefreshHomeGpsUseCase(repo),
        )..add(const LoadHomeCockpitEvent());
        await Future.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.status, HomeLoadStatus.loaded);
        expect(bloc.state.selectedHeroDevice, HomeHeroDevice.gps);
        expect(bloc.state.activeVehicle?.name, 'Honda HR-V');

        // Switch to Dashcam and toggle camera angle & stream
        bloc
          ..add(const SelectHomeHeroDeviceEvent(HomeHeroDevice.dashcam))
          ..add(const ToggleDashcamCameraEvent())
          ..add(const ToggleDashcamStreamEvent());
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.selectedHeroDevice, HomeHeroDevice.dashcam);
        expect(bloc.state.summary?.dashcamSnapshot.isRearCamera, isTrue);
        expect(bloc.state.summary?.dashcamSnapshot.isStreaming, isFalse);

        // Refresh GPS
        bloc.add(const RefreshHomeGpsEvent());
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.isRefreshingGps, isFalse);
        expect(bloc.state.summary?.gpsSnapshot.lastUpdatedAt, fixedNow);

        // Switch to vehicle with no IoT devices -> defaults to HomeHeroDevice.empty
        bloc.add(const SelectHomeVehicleEvent('veh-pcx-3456'));
        await Future.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.activeVehicle?.name, 'Honda PCX 160');
        expect(bloc.state.selectedHeroDevice, HomeHeroDevice.empty);

        await bloc.close();
      },
    );

    test('HomeBloc emits error state when repository fails', () async {
      final repo = HomeRepositoryImpl(_FailingHomeDataSource());
      final bloc = HomeBloc(
        getHomeCockpitUseCase: GetHomeCockpitUseCase(repo),
        refreshHomeGpsUseCase: RefreshHomeGpsUseCase(repo),
      )..add(const LoadHomeCockpitEvent());
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, HomeLoadStatus.error);
      expect(bloc.state.errorMessage, isNotNull);
      await bloc.close();
    });

    test('GlobalSearchBloc filters by query and scope in O(n) and clears cleanly', () async {
      final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
      final bloc = GlobalSearchBloc(getSearchCatalogUseCase: GetGlobalSearchCatalogUseCase(repo))
        ..add(const LoadGlobalSearchEvent());
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, SearchLoadStatus.loaded);
      expect(bloc.state.isDiscoveryMode, isTrue);

      bloc.add(const UpdateSearchQueryEvent('BiLED'));
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.isDiscoveryMode, isFalse);
      expect(bloc.state.filteredItems, isNotEmpty);

      bloc.add(const SelectSearchScopeEvent(SearchScope.iot));
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredItems.every((e) => e.scope == SearchScope.iot), isTrue);

      bloc
        ..add(const ClearSearchQueryEvent())
        ..add(const SelectSearchScopeEvent(SearchScope.all));
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.isDiscoveryMode, isTrue);

      await bloc.close();
    });

    test('DriveClubBloc loads leaderboard and switches Mobil/Motor category', () async {
      final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
      final bloc = DriveClubBloc(
        getDriveClubLeaderboardUseCase: GetDriveClubLeaderboardUseCase(repo),
      )..add(const LoadDriveClubEvent());
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, DriveClubLoadStatus.loaded);
      expect(bloc.state.selectedCategory, DriveClubCategory.mobil);
      expect(bloc.state.activeEntries.first.name, 'Budi Santoso');

      bloc.add(const SelectDriveClubCategoryEvent(DriveClubCategory.motor));
      await Future.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.selectedCategory, DriveClubCategory.motor);
      expect(bloc.state.activeEntries.first.name, 'Agung Gunawan');
      expect(bloc.state.currentUserEntry?.rank, 18);

      await bloc.close();
    });
  });

  group('Fase 2 Widget & Responsiveness Tests (360x640, 390x844, 768x1024)', () {
    const viewports = <String, Size>{
      'Small Phone 360x640': Size(360, 640),
      'Standard Phone 390x844': Size(390, 844),
      'Tablet 768x1024': Size(768, 1024),
    };

    for (final entry in viewports.entries) {
      testWidgets('HomeScreen renders V1 Cockpit without overflow on ${entry.key}', (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final homeRepo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
        final homeBloc = HomeBloc(
          getHomeCockpitUseCase: GetHomeCockpitUseCase(homeRepo),
          refreshHomeGpsUseCase: RefreshHomeGpsUseCase(homeRepo),
        )..add(const LoadHomeCockpitEvent());
        final profileBloc = _createProfileBloc()..add(const LoadProfileEvent());
        await tester.pump();
        expect(profileBloc.state.status, ProfileStatus.loaded);
        final mallBloc = _createMallBloc();
        final ledBloc = _createSmartLightingBloc();
        addTearDown(() async {
          await homeBloc.close();
          await profileBloc.close();
          await mallBloc.close();
          await ledBloc.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: homeBloc),
                BlocProvider.value(value: profileBloc),
                BlocProvider.value(value: mallBloc),
                BlocProvider.value(value: ledBloc),
              ],
              child: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Honda HR-V'), findsOneWidget);
        expect(find.text('GPS Tracker'), findsOneWidget);
        expect(find.text('Hai, Aditya'), findsOneWidget);
        expect(find.text('2.450 Poin'), findsOneWidget);
        expect(find.text('LEADERBOARD'), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('HomeScreen switches between GPS, Dashcam, Smart LED, Empty, and vehicle sheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeRepo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
      final homeBloc = HomeBloc(
        getHomeCockpitUseCase: GetHomeCockpitUseCase(homeRepo),
        refreshHomeGpsUseCase: RefreshHomeGpsUseCase(homeRepo),
      )..add(const LoadHomeCockpitEvent());
      final profileBloc = _createProfileBloc();
      final mallBloc = _createMallBloc();
      final ledBloc = _createSmartLightingBloc();
      addTearDown(() async {
        await homeBloc.close();
        await profileBloc.close();
        await mallBloc.close();
        await ledBloc.close();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: homeBloc),
              BlocProvider.value(value: profileBloc),
              BlocProvider.value(value: mallBloc),
              BlocProvider.value(value: ledBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open device picker -> Dashcam 4K
      await tester.tap(find.text('GPS Tracker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dashcam 4K'));
      await tester.pumpAndSettle();
      expect(find.text('Ganti Kamera'), findsOneWidget);
      await tester.tap(find.text('Ganti Kamera'));
      await tester.pump();
      expect(find.text('Kamera Belakang'), findsOneWidget);

      // Open device picker -> Smart Lamp BLE
      await tester.tap(find.text('Dashcam 4K'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Smart Lamp BLE'));
      await tester.pumpAndSettle();
      expect(find.text('Smart Lamp'), findsOneWidget);

      // Open vehicle picker -> Honda PCX 160 (auto empty hero)
      await tester.tap(find.text('Honda HR-V'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Honda PCX 160'));
      await tester.pumpAndSettle();
      expect(find.text('Belum Ada Aksesoris Tertaut'), findsOneWidget);
      expect(find.text('Tautkan Perangkat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'HomeSearchScreen renders cleanly on 360x640, filters scopes, and shows empty state',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
        final bloc = GlobalSearchBloc(getSearchCatalogUseCase: GetGlobalSearchCatalogUseCase(repo))
          ..add(const LoadGlobalSearchEvent());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider.value(value: bloc, child: const HomeSearchScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PENCARIAN POPULER'), findsOneWidget);
        expect(find.text('JELAJAHI CEPAT'), findsOneWidget);

        // Tap popular chip
        await tester.tap(find.text('BiLED Matrix'));
        await tester.pumpAndSettle();
        expect(find.text('HASIL PENCARIAN'), findsOneWidget);

        // Switch scope to Bengkel
        await tester.tap(find.text('Bengkel'));
        await tester.pumpAndSettle();

        // Enter query with zero matches
        await tester.enterText(find.byType(TextField), 'tidak-ada-xyz');
        await tester.pumpAndSettle();
        expect(find.text('Hasil Tidak Ditemukan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DriveClubLeaderboardScreen renders cleanly on 360x640, toggles Motor, and opens Share sheet',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
        final bloc = DriveClubBloc(
          getDriveClubLeaderboardUseCase: GetDriveClubLeaderboardUseCase(repo),
        )..add(const LoadDriveClubEvent());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider.value(value: bloc, child: const DriveClubLeaderboardScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Klasemen Nasional'), findsOneWidget);
        expect(find.text('Hadiah 10 Besar'), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('#14'), findsOneWidget);

        // Switch to Motor
        await tester.tap(find.text('Motor'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Agung Gunawan'), findsOneWidget);
        expect(find.text('#18'), findsOneWidget);

        // Open Share sheet
        await tester.tap(find.text('Share'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Bagikan Peringkat DriveClub'), findsOneWidget);
        expect(find.text('Salin Ringkasan Prestasi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Review Fase 2 fixes (F2-01 s/d F2-07)', () {
    const product = MallProductEntity(
      id: 7,
      categoryId: 1,
      productName: 'Foglamp PF2',
      name: 'Luximos Foglamp PF2 Tri-Color',
      subtitle: 'Plug & Play',
      sku: 'PF2-65W',
      price: 1000000,
      discPrice: 800000,
      stock: 5,
    );

    test('HomeUnavailableDataSource maps every call to FeatureUnavailableFailure', () async {
      const repo = HomeRepositoryImpl(HomeUnavailableDataSource());
      final results = <Either<Failure, Object>>[
        await repo.getHomeCockpit(),
        await repo.refreshGpsSnapshot('veh-1'),
        await repo.getSearchCatalog(),
        await repo.getDriveClubLeaderboard(),
      ];
      for (final result in results) {
        final failure = result.fold((f) => f, (_) => null);
        expect(failure, isA<FeatureUnavailableFailure>());
        expect(failure!.message, contains('segera hadir'));
      }
    });

    test('All Home BLoCs expose an unavailable status (no demo data outside dev)', () async {
      const repo = HomeRepositoryImpl(HomeUnavailableDataSource());
      final home = _createHomeBloc(const HomeUnavailableDataSource());
      final search = GlobalSearchBloc(getSearchCatalogUseCase: const GetGlobalSearchCatalogUseCase(repo));
      final club = DriveClubBloc(
        getDriveClubLeaderboardUseCase: const GetDriveClubLeaderboardUseCase(repo),
      );
      addTearDown(() async {
        await home.close();
        await search.close();
        await club.close();
      });

      final homeDone = home.stream.firstWhere((s) => s.status == HomeLoadStatus.unavailable);
      final searchDone = search.stream.firstWhere((s) => s.status == SearchLoadStatus.unavailable);
      final clubDone = club.stream.firstWhere((s) => s.status == DriveClubLoadStatus.unavailable);
      home.add(const LoadHomeCockpitEvent());
      search.add(const LoadGlobalSearchEvent());
      club.add(const LoadDriveClubEvent());
      await Future.wait([homeDone, searchDone, clubDone]);
      expect(home.state.summary, isNull);
    });

    test('Search DTO maps destination strings to SearchDestination (no route strings)', () async {
      final catalog = GlobalSearchCatalogModel.fromJson({
        'items': [
          for (final d in [
            'mall',
            'garage',
            'ticket_lookup',
            'accessories',
            'smart_lamp_studio',
            '?',
          ])
            {'id': d, 'title': d, 'scope': 'product', 'destination': d},
        ],
      }).toEntity();
      expect(catalog.items.map((i) => i.destination).toList(), [
        SearchDestination.mallCatalog,
        SearchDestination.garageBooking,
        SearchDestination.ticketLookup,
        SearchDestination.accessories,
        SearchDestination.smartLampStudio,
        SearchDestination.mallCatalog,
      ]);
    });

    testWidgets('HomeScreen shows "Segera Hadir" instead of fake cockpit when unavailable', (
      tester,
    ) async {
      await _pumpHome(
        tester,
        homeBloc: _createHomeBloc(const HomeUnavailableDataSource())
          ..add(const LoadHomeCockpitEvent()),
        profileBloc: _createProfileBloc(),
        mallBloc: _createMallBloc(),
      );
      expect(find.text('Segera Hadir'), findsOneWidget);
      expect(find.text('Honda HR-V'), findsNothing);
      expect(find.text('2.450 Poin'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Greeting never invents a user and hides Produk Terbaik when catalog is empty', (
      tester,
    ) async {
      await _pumpHome(
        tester,
        homeBloc: _createHomeBloc(HomeDemoDataSource(now: () => fixedNow))
          ..add(const LoadHomeCockpitEvent()),
        profileBloc: _createProfileBloc(),
        mallBloc: _createMallBloc()..add(const InitMallEvent()),
      );
      expect(find.text('Hai, Sobat Nine'), findsOneWidget);
      expect(find.textContaining('Aditya'), findsNothing);
      expect(find.text('PRODUK TERBAIK'), findsNothing);
      expect(find.textContaining('Luminos'), findsNothing);
    });

    testWidgets('Produk Terbaik shows only real Mall products with their real discount', (
      tester,
    ) async {
      await _pumpHome(
        tester,
        homeBloc: _createHomeBloc(HomeDemoDataSource(now: () => fixedNow))
          ..add(const LoadHomeCockpitEvent()),
        profileBloc: _createProfileBloc(),
        mallBloc: _createMallBloc(const [product])..add(const InitMallEvent()),
      );
      expect(find.text('PRODUK TERBAIK'), findsOneWidget);
      expect(find.text('Luximos Foglamp PF2 Tri-Color'), findsOneWidget);
      expect(find.text('-20%'), findsOneWidget);
      expect(find.text('4.9'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Failed vehicle switch keeps the cockpit and shows a friendly SnackBar', (
      tester,
    ) async {
      final homeBloc = _createHomeBloc(_VehicleSwitchFailsDataSource(now: () => fixedNow))
        ..add(const LoadHomeCockpitEvent());
      await _pumpHome(
        tester,
        homeBloc: homeBloc,
        profileBloc: _createProfileBloc(),
        mallBloc: _createMallBloc(),
      );
      homeBloc.add(const SelectHomeVehicleEvent('veh-zenix-8888'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('SocketException'), findsNothing);
      expect(find.text('Honda HR-V'), findsOneWidget);
    });

    testWidgets('Search result navigates by semantic destination (ticket lookup)', (tester) async {
      final repo = HomeRepositoryImpl(HomeDemoDataSource(now: () => fixedNow));
      final bloc = GlobalSearchBloc(getSearchCatalogUseCase: GetGlobalSearchCatalogUseCase(repo))
        ..add(const LoadGlobalSearchEvent());
      addTearDown(bloc.close);
      final router = GoRouter(
        initialLocation: RouteNames.homeSearch,
        routes: [
          GoRoute(
            path: RouteNames.homeSearch,
            builder: (_, _) => BlocProvider.value(value: bloc, child: const HomeSearchScreen()),
          ),
          GoRoute(
            path: RouteNames.ticketLookup,
            builder: (_, _) => const Scaffold(body: Text('ticket-lookup-page')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Lacak Tiket');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lacak Tiket Booking & Digital SPK'));
      await tester.pumpAndSettle();

      expect(find.text('ticket-lookup-page'), findsOneWidget);
    });

    testWidgets('DriveClub shows "Segera Hadir" with a Kembali action when unavailable', (
      tester,
    ) async {
      const repo = HomeRepositoryImpl(HomeUnavailableDataSource());
      final bloc = DriveClubBloc(
        getDriveClubLeaderboardUseCase: const GetDriveClubLeaderboardUseCase(repo),
      )..add(const LoadDriveClubEvent());
      addTearDown(bloc.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(value: bloc, child: const DriveClubLeaderboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Segera Hadir'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);
    });
  });
}
