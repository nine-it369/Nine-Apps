import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_apps/shared/widgets/controls/filter_pill.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/router/route_names.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/auth/domain/entities/user_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/repositories/i_mall_repository.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_payment_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_product_detail_bloc.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_landing_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_payment_sse_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_product_detail_screen.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_address_entity.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_order_summary_entity.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:nine_apps/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_event.dart';
import 'package:nine_apps/features/profile/presentation/screens/order_history_screen.dart';

import '../../support/fake_account_repository.dart';

const _product = MallProductEntity(
  id: 7,
  categoryId: 3,
  productName: 'LUXIMOS',
  name: 'Projector X7',
  subtitle: 'BiLED 3 inci',
  sku: 'X7',
  price: 2000000,
  discPrice: 1500000,
  isFlashSale: true,
  slug: 'projector-x7',
  stock: 4,
  galleryUrls: ['assets/mall/banner_nine_autoseries.png'],
);

class _Repo implements IMallRepository {
  bool failTracking = false;
  bool failDetail = false;
  final queries = <MallCatalogQuery>[];
  MallPaymentStatus paymentStatus = MallPaymentStatus.paid;

  @override
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels() async => Either.right(const []);
  @override
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories() async =>
      Either.right(const [MallCategoryEntity(id: 3, name: 'Projector', slug: 'projector')]);
  @override
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses() async =>
      Either.right(const [MallWarehouseEntity(id: 1, name: 'Gudang Surabaya')]);
  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) async {
    queries.add(query);
    return Either.right(const MallCatalogPage(items: [_product], total: 1));
  }

  @override
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights() async =>
      Either.right(const []);
  @override
  Future<Either<Failure, MallProductEntity>> getVariantDetail(int id, {int? warehouseId}) async =>
      failDetail ? Either.left(const ServerFailure('Produk tidak ditemukan.')) : Either.right(_product);
  @override
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async =>
      Either.right(const [_product]);
  @override
  Future<Either<Failure, List<MallVideoEntity>>> getVideos() async => Either.right(const [
        MallVideoEntity(id: 1, title: 'Instalasi BiLED', description: 'Tutorial', posterUrl: ''),
        MallVideoEntity(id: 2, title: 'Review Foglamp', description: 'Uji jalan', posterUrl: ''),
      ]);
  @override
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers() async => Either.right(const []);
  @override
  Future<Either<Failure, List<MallProductReviewEntity>>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) async =>
      Either.right(const []);
  @override
  Future<Either<Failure, List<MallPaymentMethodEntity>>> getPaymentMethods() async =>
      Either.right(const []);
  @override
  Future<Either<Failure, MallOrderPreviewEntity>> previewOrder(MallCheckoutRequest request) async =>
      Either.left(const ServerFailure('n/a'));
  @override
  Future<Either<Failure, MallPaymentSessionEntity>> createOrderAndPayment(
    MallCheckoutRequest request,
  ) async =>
      Either.left(const ServerFailure('n/a'));
  @override
  Future<Either<Failure, MallPaymentSessionEntity>> getPayment(String orderNumber) async =>
      Either.right(
        MallPaymentSessionEntity(
          orderNumber: orderNumber,
          amount: 185000,
          paymentType: 'bank_transfer',
          vaNumber: '8277',
          status: paymentStatus,
        ),
      );
  @override
  Stream<MallPaymentStatus> watchPaymentStatus(String orderNumber) => const Stream.empty();
  @override
  void stopWatchingPayment() {}
  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(String awb) async => failTracking
      ? Either.left(const ServerFailure('Nomor resi tidak ditemukan.'))
      : Either.right(
          MallShipmentTrackingEntity(
            awbNumber: awb,
            courier: 'J&T Express',
            status: 'Transit',
            lastLocation: 'DC Surabaya',
          ),
        );
}

class _Profile implements IProfileRepository {
  bool failOrders = false;

  @override
  Future<Either<Failure, UserEntity>> getProfile() async =>
      Either.right(const UserEntity(id: 1, name: 'Budi', phone: '0812', referralCode: 'R'));
  @override
  Future<Either<Failure, UserEntity>> updateProfile({required String name, String? email}) =>
      getProfile();
  @override
  Future<Either<Failure, void>> changePassword({
    required String newPassword,
  }) async =>
      Either.right(null);
  @override
  Future<Either<Failure, List<VoucherEntity>>> getCustomerVouchers() async => Either.right(const []);
  @override
  Future<Either<Failure, List<CustomerAddressEntity>>> getAddresses() async => Either.right(const []);
  @override
  Future<Either<Failure, List<CustomerOrderSummaryEntity>>> getOrders() async => failOrders
      ? Either.left(const ServerFailure('Gagal memuat riwayat pesanan.'))
      : Either.right([
          CustomerOrderSummaryEntity(
            id: 1,
            orderNumber: 'INV-1',
            totalAmount: 185000,
            status: 'pending',
            createdAt: DateTime(2026, 12, 11),
          ),
          CustomerOrderSummaryEntity(
            id: 2,
            orderNumber: 'INV-2',
            totalAmount: 900000,
            status: 'shipped',
            createdAt: DateTime(2026, 12, 9),
            trackingNumber: 'JT77',
          ),
        ]);
}

ProfileBloc _profileBloc(_Profile repo) => ProfileBloc(
      getProfileUseCase: GetProfileUseCase(repo),
      updateProfileUseCase: UpdateProfileUseCase(repo),
      changePasswordUseCase: ChangePasswordUseCase(repo),
      getCustomerVouchersUseCase: GetCustomerVouchersUseCase(repo),
      getAddressesUseCase: GetAddressesUseCase(repo),
      getOrdersUseCase: GetOrdersUseCase(repo),
    )..add(const LoadProfileEvent());

Future<GoRouter> _pump(
  WidgetTester tester,
  Widget home, {
  required List<BlocProvider> providers,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  Widget page(String label) => Scaffold(body: Text('page:$label'));
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: RouteNames.mallProductDetail, builder: (_, s) => page('pdp')),
      GoRoute(path: RouteNames.mallCategory, builder: (_, s) => page('category')),
      GoRoute(path: RouteNames.mallCart, builder: (_, _) => page('cart')),
      GoRoute(path: RouteNames.booking, builder: (_, _) => page('booking')),
      GoRoute(path: RouteNames.orderHistory, builder: (_, _) => page('orders')),
      GoRoute(path: RouteNames.mall, builder: (_, _) => page('mall')),
      GoRoute(path: RouteNames.mallPayment, builder: (_, s) => page('pay:${s.pathParameters['orderId']}')),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: providers,
      child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
  return router;
}

MallBloc _mallBloc(_Repo repo) => MallBloc(
      getMallHomeDataUseCase: GetMallHomeDataUseCase(repo),
      trackMallShipmentUseCase: TrackMallShipmentUseCase(repo),
    )..add(const InitMallEvent());

void main() {
  testWidgets('Landing: open product & category, search, AWB tracking, video sheet', (tester) async {
    final repo = _Repo();
    final mall = _mallBloc(repo);
    addTearDown(mall.close);
    final router = await _pump(
      tester,
      const MallLandingScreen(),
      providers: [BlocProvider<MallBloc>.value(value: mall)],
    );

    await tester.tap(find.text('Projector X7').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:pdp'), findsOneWidget);
    router.pop();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Lihat Semua').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:category'), findsOneWidget);
    router.pop();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(FilterPill, 'Projector'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Hasil Katalog'), findsOneWidget);
    expect(repo.queries.last.categoryIds, [3]);
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).first, 'proj');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Hasil Katalog'), findsOneWidget);
    expect(repo.queries.last.search, isEmpty); // waits until typing pauses
    await tester.pump(const Duration(milliseconds: 400));
    expect(repo.queries.last.search, 'proj');
    expect(find.text('1 produk ditemukan'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).last, 'JT123');
    await tester.tap(find.text('Lacak'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Status Pengiriman'), findsOneWidget);
    expect(find.text('DC Surabaya'), findsOneWidget);
    Navigator.of(tester.element(find.text('Status Pengiriman'))).pop();
    await tester.pump(const Duration(milliseconds: 300));

    repo.failTracking = true;
    await tester.enterText(find.byType(TextField).last, 'JT404');
    await tester.tap(find.text('Lacak'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Nomor resi tidak ditemukan.'), findsOneWidget);

    await tester.tap(find.text('Review Foglamp'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Uji jalan'), findsWidgets);
  });

  testWidgets('PDP: share, fullscreen gallery, cart & booking CTAs, load error', (tester) async {
    final repo = _Repo();
    final mall = _mallBloc(repo);
    final detail = MallProductDetailBloc(
      getDetailUseCase: GetMallProductDetailUseCase(repo),
      getReviewsUseCase: GetMallProductReviewsUseCase(repo),
    )..add(const LoadMallProductDetailEvent(productId: 7, initialProduct: _product));
    addTearDown(mall.close);
    addTearDown(detail.close);
    final router = await _pump(
      tester,
      const MallProductDetailScreen(),
      providers: [
        BlocProvider<MallBloc>.value(value: mall),
        BlocProvider<MallProductDetailBloc>.value(value: detail),
      ],
    );

    await tester.tap(find.byIcon(TablerIcons.share));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SnackBar), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(SnackBar))).removeCurrentSnackBar();
    await tester.pump();

    await tester.tap(find.byType(PageView).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(InteractiveViewer), findsOneWidget);
    Navigator.of(tester.element(find.byType(InteractiveViewer))).pop();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('+ Keranjang'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(mall.state.cartItems.single.product.id, 7);

    await tester.tap(find.text('Booking Pasang'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:booking'), findsOneWidget);
    router.pop();
    await tester.pump(const Duration(milliseconds: 300));

    repo.failDetail = true;
    final broken = MallProductDetailBloc(
      getDetailUseCase: GetMallProductDetailUseCase(repo),
      getReviewsUseCase: GetMallProductReviewsUseCase(repo),
    )..add(const LoadMallProductDetailEvent(productId: 99));
    addTearDown(broken.close);
    await _pump(
      tester,
      const MallProductDetailScreen(),
      providers: [
        BlocProvider<MallBloc>.value(value: mall),
        BlocProvider<MallProductDetailBloc>.value(value: broken),
      ],
    );
    expect(find.text('Produk Tidak Dapat Dimuat'), findsOneWidget);
  });

  testWidgets('Payment screen: paid & expired states from the backend', (tester) async {
    final repo = _Repo();
    final paid = MallPaymentBloc(
      getPaymentUseCase: GetMallPaymentUseCase(repo),
      watchPaymentUseCase: WatchMallPaymentUseCase(repo),
    )..add(const StartMallPaymentWatchEvent('INV-1'));
    addTearDown(paid.close);
    await _pump(
      tester,
      const MallPaymentSseScreen(),
      providers: [BlocProvider<MallPaymentBloc>.value(value: paid)],
    );
    expect(find.text('Pembayaran Terverifikasi!'), findsOneWidget);
    await tester.tap(find.text('Lihat Riwayat Pesanan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:orders'), findsOneWidget);

    repo.paymentStatus = MallPaymentStatus.expired;
    final expired = MallPaymentBloc(
      getPaymentUseCase: GetMallPaymentUseCase(repo),
      watchPaymentUseCase: WatchMallPaymentUseCase(repo),
    )..add(const StartMallPaymentWatchEvent('INV-2'));
    addTearDown(expired.close);
    await _pump(
      tester,
      const MallPaymentSseScreen(),
      providers: [BlocProvider<MallPaymentBloc>.value(value: expired)],
    );
    expect(find.text('Batas waktu pembayaran habis'), findsOneWidget);
  });

  testWidgets('Order history: filter, real "Bayar Sekarang", tracking & load error', (tester) async {
    final repo = _Repo();
    final mall = _mallBloc(repo);
    final profileRepo = _Profile();
    final profile = _profileBloc(profileRepo);
    final account = FakeAccountRepository();
    addTearDown(mall.close);
    addTearDown(profile.close);
    final router = await _pump(
      tester,
      withAccountActions(const OrderHistoryScreen(), account),
      providers: [
        BlocProvider<MallBloc>.value(value: mall),
        BlocProvider<ProfileBloc>.value(value: profile),
      ],
    );

    // Cancelling asks first, then tells the backend which order.
    await tester.tap(find.text('Batalkan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(account.cancelled, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'Batalkan Pesanan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(account.cancelled, ['INV-1']);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Bayar Sekarang'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:pay:INV-1'), findsOneWidget);
    router.pop();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Lacak Resi'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('page:pay:INV-1'), findsNothing);

    profileRepo.failOrders = true;
    final failing = _profileBloc(profileRepo);
    addTearDown(failing.close);
    await _pump(
      tester,
      withAccountActions(const OrderHistoryScreen()),
      providers: [
        BlocProvider<MallBloc>.value(value: mall),
        BlocProvider<ProfileBloc>.value(value: failing),
      ],
    );
    expect(find.text('Riwayat Pesanan Belum Dapat Dimuat'), findsOneWidget);
    expect(find.text('Gagal memuat riwayat pesanan.'), findsOneWidget);
  });
}
