import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/network/interceptors/auth_interceptor.dart';
import 'package:nine_apps/core/router/route_names.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/auth/domain/entities/user_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_remote_datasource.dart';
import 'package:nine_apps/features/mall/data/models/mall_models.dart';
import 'package:nine_apps/features/mall/data/repositories/mall_repository_impl.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/repositories/i_mall_repository.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_checkout_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_payment_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_product_detail_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_state.dart';
import 'package:nine_apps/features/mall/presentation/mall_category_args.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_cart_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_category_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_checkout_screen.dart';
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
import '../../support/load_fonts.dart';

import '../../support/fake_account_repository.dart';

const _whSurabaya = MallWarehouseEntity(
  id: 1,
  name: 'Gudang Utama Surabaya (Rungkut)',
  city: 'Surabaya',
  distanceText: '3.2 km dari lokasi Anda',
);

const _whJakarta = MallWarehouseEntity(
  id: 2,
  name: 'Gudang Jakarta Barat (Daan Mogot)',
  city: 'Jakarta Barat',
  distanceText: '8.5 km dari lokasi Anda',
);

const _sampleCategories = [
  MallCategoryEntity(id: 13, name: 'BiLED Pro', slug: 'biled-pro'),
  MallCategoryEntity(id: 2, name: 'Foglamp Laser', slug: 'foglamp-laser'),
];

const _sampleProducts = [
  MallProductEntity(
    id: 101,
    categoryId: 13,
    productName: 'LUXIMOS',
    name: 'BiLED Matrix Pro 3.0 Laser',
    subtitle: 'Cut-off presisi 60W all-weather',
    sku: 'BLD-MX-300',
    price: 2450000,
    discPrice: 1850000,
    installationPrice: 150000,
    isFlashSale: true,
    slug: 'biled-matrix-pro-30',
    description: 'Projector BiLED 3 inci dengan pendinginan tembaga.',
    stock: 12,
    warehouseStocks: {1: 12, 2: 0},
    specs: {'Daya': '60W', 'Garansi': '24 Bulan'},
    variants: [
      MallProductVariantOptionEntity(
        id: 1,
        name: 'H4 Universal',
        sku: 'BLD-MX-H4',
        price: 2450000,
        discPrice: 1850000,
        stock: 8,
      ),
      MallProductVariantOptionEntity(
        id: 2,
        name: 'H11 / HB3',
        sku: 'BLD-MX-H11',
        price: 2550000,
        discPrice: 1950000,
        stock: 4,
      ),
    ],
    rating: 4.9,
    reviewCount: 2,
  ),
  MallProductEntity(
    id: 102,
    categoryId: 2,
    productName: 'NINE LUX',
    name: 'Foglamp PF2 Dual Laser',
    subtitle: 'Tahan air IP68 3000K/6000K',
    sku: 'FOG-PF2',
    price: 1315000,
    discPrice: 939900,
    slug: 'foglamp-pf2-dual-laser',
    stock: 5,
    warehouseStocks: {1: 5, 2: 9},
  ),
  MallProductEntity(
    id: 103,
    categoryId: 13,
    productName: 'LX-TRIX',
    name: 'Relay Set RL5 80A',
    subtitle: 'Kabel harness anti panas',
    sku: 'RLY-RL5',
    price: 186000,
    discPrice: 132900,
    slug: 'relay-set-rl5',
    warehouseStocks: {1: 0, 2: 14},
  ),
];

const _sampleVouchers = [
  MallVoucherEntity(
    code: 'PAKET100K',
    title: 'Diskon Suku Cadang',
    subtitle: 'Min. belanja Rp 300.000',
    discountLabel: '100Rb',
    discountUnit: 'OFF',
    minPurchase: 300000,
  ),
];

const _sampleReviews = [
  MallProductReviewEntity(
    id: 1,
    authorName: 'Hendra W.',
    vehicleModel: 'Honda HR-V',
    rating: 5,
    comment: 'Cut-off sangat rapi dan tidak menyilaukan lawan arah.',
  ),
];

const _paymentMethods = [
  MallPaymentMethodEntity(slug: 'qris', name: 'QRIS', category: 'qris'),
  MallPaymentMethodEntity(slug: 'bni_va', name: 'BNI', category: 'va', description: 'Bank Nasional Indonesia'),
];

const _jntReg = MallShippingOptionEntity(
  courierCode: 'jnt',
  courierName: 'J&T Express',
  serviceType: 'EZ',
  cost: 28000,
  etd: '1-2 hari',
);

const _jneYes = MallShippingOptionEntity(
  courierCode: 'jne',
  courierName: 'JNE',
  serviceType: 'YES',
  cost: 45000,
  etd: '1 hari',
);

const _qrisSession = MallPaymentSessionEntity(
  orderNumber: 'ORD-2026-0901',
  amount: 1878000,
  paymentType: 'qris',
  qrImageUrl: 'https://api.midtrans.test/qris/ORD-2026-0901.png',
);

const _vaSession = MallPaymentSessionEntity(
  orderNumber: 'INV-2026-1002',
  amount: 185000,
  paymentType: 'bank_transfer',
  vaNumber: '8277000123456',
  vaBank: 'bni',
);

class _FakeMallRepository implements IMallRepository {
  bool failProducts = false;
  bool failCheckout = false;
  bool failDetail = false;
  MallPaymentStatus nextPaymentStatus = MallPaymentStatus.paid;

  @override
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels() async =>
      Either.right(const [
        MallCarouselEntity(
          batchName: 'home',
          imageUrl: 'assets/mall/banner_nine_autoseries.png',
        ),
      ]);

  @override
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories() async =>
      Either.right(_sampleCategories);

  @override
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses() async =>
      Either.right(const [_whSurabaya, _whJakarta]);

  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) async {
    if (failProducts) {
      return Either.left(const ServerFailure('Server Nine Mall sibuk.'));
    }
    return Either.right(MallCatalogPage(items: _sampleProducts, total: _sampleProducts.length));
  }

  @override
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, MallProductEntity>> getVariantDetail(
    int id, {
    int? warehouseId,
  }) async {
    if (failDetail) {
      return Either.left(const ServerFailure('Detail tidak ditemukan.'));
    }
    return Either.right(
      _sampleProducts.firstWhere((p) => p.id == id, orElse: () => _sampleProducts.first),
    );
  }

  @override
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async =>
      Either.right([_sampleProducts.first]);

  @override
  Future<Either<Failure, List<MallVideoEntity>>> getVideos() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers() async =>
      Either.right(_sampleVouchers);

  @override
  Future<Either<Failure, List<MallProductReviewEntity>>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) async =>
      Either.right(_sampleReviews);

  final paymentStatuses = StreamController<MallPaymentStatus>.broadcast();
  bool failPreview = false;
  bool failPaymentLookup = false;
  bool stopped = false;
  final previewRequests = <MallCheckoutRequest>[];
  MallPaymentSessionEntity lookupSession = _vaSession;

  @override
  Future<Either<Failure, List<MallPaymentMethodEntity>>> getPaymentMethods() async =>
      Either.right(_paymentMethods);

  @override
  Future<Either<Failure, MallOrderPreviewEntity>> previewOrder(MallCheckoutRequest request) async {
    previewRequests.add(request);
    if (failPreview) return Either.left(const ServerFailure('Ongkir belum dapat dihitung.'));
    final shipping = request.shipping ?? _jntReg;
    return Either.right(
      MallOrderPreviewEntity(
        subtotal: 1850000,
        shippingCost: shipping.cost,
        koinDiscount: request.useKoin ? 24500 : 0,
        grandTotal: 1850000 + shipping.cost - (request.useKoin ? 24500 : 0),
        maxKoinAllowed: 2000,
        selectedShipping: shipping,
        shippingOptions: const [_jntReg, _jneYes],
      ),
    );
  }

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> createOrderAndPayment(
    MallCheckoutRequest request,
  ) async {
    if (failCheckout) {
      return Either.left(const ServerFailure('Checkout gagal diproses.'));
    }
    return Either.right(_qrisSession);
  }

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> getPayment(String orderNumber) async {
    if (failPaymentLookup) {
      return Either.left(const ServerFailure('Instruksi pembayaran belum tersedia.'));
    }
    return Either.right(lookupSession.copyWith(status: nextPaymentStatus));
  }

  @override
  Stream<MallPaymentStatus> watchPaymentStatus(String orderNumber) => paymentStatuses.stream;

  @override
  void stopWatchingPayment() => stopped = true;

  Future<void> dispose() => paymentStatuses.close();

  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(
    String awbOrOrderNumber,
  ) async =>
      Either.right(
        MallShipmentTrackingEntity(
          awbNumber: awbOrOrderNumber,
          courier: 'J&T Express',
          status: 'Dalam Pengiriman',
          lastLocation: 'DC Surabaya Rungkut',
        ),
      );
}

class _FakeProfileRepo implements IProfileRepository {
  @override
  Future<Either<Failure, UserEntity>> getProfile() async => Either.right(
        const UserEntity(
          id: 1,
          name: 'Aditya Pratama',
          phone: '081234567890',
          email: 'aditya@nine.id',
          referralCode: 'NINE99',
          nineKoinBalance: 2450,
          isVerified: true,
        ),
      );

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    String? email,
  }) =>
      getProfile();

  @override
  Future<Either<Failure, void>> changePassword({
    required String newPassword,
  }) async =>
      Either.right(null);

  @override
  Future<Either<Failure, List<VoucherEntity>>> getCustomerVouchers() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<CustomerAddressEntity>>> getAddresses() async =>
      Either.right(const [
        CustomerAddressEntity(
          id: 1,
          label: 'Rumah Surabaya',
          recipientName: 'Aditya Pratama',
          phone: '081234567890',
          fullAddress: 'Jl. Mayjen Sungkono No. 88',
          city: 'Surabaya',
          province: 'Jawa Timur',
          postalCode: '60225',
          isPrimary: true,
        ),
      ]);

  @override
  Future<Either<Failure, List<CustomerOrderSummaryEntity>>> getOrders() async =>
      Either.right([
        CustomerOrderSummaryEntity(
          id: 1,
          orderNumber: 'INV-2026-1001',
          totalAmount: 1850000,
          status: 'shipped',
          createdAt: DateTime(2026, 12, 10),
          courier: 'J&T Express',
          trackingNumber: 'JT882910293',
        ),
        CustomerOrderSummaryEntity(
          id: 2,
          orderNumber: 'INV-2026-1002',
          totalAmount: 185000,
          status: 'pending',
          createdAt: DateTime.now(),
          courier: 'JNE YES',
        ),
        CustomerOrderSummaryEntity(
          id: 3,
          orderNumber: 'INV-2026-1003',
          totalAmount: 939900,
          status: 'completed',
          createdAt: DateTime(2026, 11, 20),
          courier: 'J&T Express',
        ),
        CustomerOrderSummaryEntity(
          id: 4,
          orderNumber: 'INV-2026-1004',
          totalAmount: 450000,
          status: 'cancelled',
          createdAt: DateTime(2026, 11, 10),
        ),
      ]);
}

class _StubRemoteDataSource implements IMallRemoteDataSource {
  bool shouldThrow = false;

  @override
  Future<List<MallCarouselModel>> getCarousels() async {
    if (shouldThrow) throw const ServerException(message: 'Carousel error');
    return const [MallCarouselModel(batchName: 'home', imageUrl: 'https://nine.co.id/a.png')];
  }

  @override
  Future<List<MallCategoryModel>> getCategories() async {
    if (shouldThrow) throw const NetworkException('Offline');
    return const [MallCategoryModel(id: 1, name: 'BiLED', slug: 'biled')];
  }

  @override
  Future<List<MallWarehouseModel>> getWarehouses() async {
    if (shouldThrow) throw StateError('Unexpected');
    return const [MallWarehouseModel(id: 1, name: 'Gudang Surabaya')];
  }

  @override
  Future<MallCatalogPage> getVariants(MallCatalogQuery query) async {
    if (shouldThrow) throw const ServerException(message: 'Variants error');
    return const MallCatalogPage();
  }

  @override
  Future<List<MallHighlightModel>> getHighlights() async => const [];

  @override
  Future<List<MallCartItemModel>> getCart() async => const [];

  @override
  Future<void> addToCart(CartItemEntity item) async {}

  @override
  Future<void> updateCartQuantity(int cartId, int quantity) async {}

  @override
  Future<void> setCartChecked(int cartId, {required bool isChecked}) async {}

  @override
  Future<void> removeCartItem(int cartId) async {}

  @override
  Future<MallProductModel> getVariantDetail(int id, {int? warehouseId}) async {
    if (shouldThrow) throw const ServerException(message: 'Detail error');
    return const MallProductModel(
      id: 1,
      categoryId: 1,
      productName: 'LUXIMOS',
      name: 'X9',
      subtitle: 'LED',
      sku: 'X9',
      price: 500000,
      discPrice: 350000,
    );
  }

  @override
  Future<List<MallProductModel>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async =>
      const [];

  @override
  Future<List<MallVideoModel>> getVideos() async => const [];

  @override
  Future<List<MallVoucherModel>> getVouchers() async => const [];

  @override
  Future<List<MallProductReviewModel>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) async =>
      const [];

  @override
  Future<List<MallPaymentMethodModel>> getPaymentMethods() async {
    if (shouldThrow) throw const ServerException(message: 'Methods error');
    return const [MallPaymentMethodModel(slug: 'qris', name: 'QRIS', category: 'qris')];
  }

  @override
  Future<MallOrderPreviewModel> previewOrder(MallCheckoutRequest request) async {
    if (shouldThrow) throw const ServerException(message: 'Preview error');
    return const MallOrderPreviewModel(subtotal: 1, grandTotal: 1);
  }

  @override
  Future<MallPaymentSessionModel> createOrderAndPayment(MallCheckoutRequest request) async {
    if (shouldThrow) throw const ServerException(message: 'Order error');
    return const MallPaymentSessionModel(orderNumber: 'ORD-1', amount: 1, paymentType: 'qris');
  }

  @override
  Future<MallPaymentSessionModel> getPayment(String orderNumber) async =>
      const MallPaymentSessionModel(orderNumber: 'ORD-1', amount: 1, paymentType: 'qris');

  @override
  Future<MallShipmentTrackingModel> trackShipment(String awbOrOrderNumber) async =>
      const MallShipmentTrackingModel(
        awbNumber: 'JT1',
        courier: 'J&T',
        status: 'On Delivery',
        lastLocation: 'Surabaya',
      );
}

ProfileBloc _makeProfileBloc() {
  final repo = _FakeProfileRepo();
  return ProfileBloc(
    getProfileUseCase: GetProfileUseCase(repo),
    updateProfileUseCase: UpdateProfileUseCase(repo),
    changePasswordUseCase: ChangePasswordUseCase(repo),
    getCustomerVouchersUseCase: GetCustomerVouchersUseCase(repo),
    getAddressesUseCase: GetAddressesUseCase(repo),
    getOrdersUseCase: GetOrdersUseCase(repo),
  )..add(const LoadProfileEvent());
}

MallBloc _makeMallBloc(_FakeMallRepository repo) {
  return MallBloc(
    getMallHomeDataUseCase: GetMallHomeDataUseCase(repo),
    trackMallShipmentUseCase: TrackMallShipmentUseCase(repo),
  );
}

MallCheckoutBloc _makeCheckoutBloc(_FakeMallRepository repo) => MallCheckoutBloc(
      getPaymentMethodsUseCase: GetMallPaymentMethodsUseCase(repo),
      previewOrderUseCase: PreviewMallOrderUseCase(repo),
      createOrderUseCase: CreateMallOrderUseCase(repo),
    );

MallPaymentBloc _makePaymentBloc(_FakeMallRepository repo) => MallPaymentBloc(
      getPaymentUseCase: GetMallPaymentUseCase(repo),
      watchPaymentUseCase: WatchMallPaymentUseCase(repo),
    );

/// Captures requests and answers like the Go backend (`internal/shop`).
class _ContractBackend {
  final requests = <RequestOptions>[];
  final responses = <String, (int, Object?)>{};

  ApiClient client() {
    final dio = Dio(BaseOptions(baseUrl: 'http://mall.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final key = '${options.method} ${options.path}';
          final (code, body) = responses[key] ?? (404, {'message': '404 page not found'});
          if (code >= 400) {
            return handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: code, data: body),
                type: DioExceptionType.badResponse,
                error: ServerException(message: 'HTTP $code', statusCode: code),
              ),
            );
          }
          return handler.resolve(Response(requestOptions: options, statusCode: code, data: body));
        },
      ),
    );
    return ApiClient(dio: dio, authInterceptor: AuthInterceptor());
  }

  Map<String, dynamic> bodyOf(String method, String path) => requests
      .lastWhere((r) => r.method == method && r.path == path)
      .data as Map<String, dynamic>;
}

void main() {
  setUpAll(loadAppFonts);

  group('Fase 4 — Mall Domain, Models & Repository', () {
    test('DTO models parse backend JSON and statuses map exhaustively', () {
      final carousel = MallCarouselModel.listFromJson(const {
        'batch_name': 'home',
        'urls': ['https://directus.nine.co.id/assets/banner-1'],
      }).single;
      expect(carousel.imageUrl, 'https://directus.nine.co.id/assets/banner-1');

      final product = MallProductModel.fromJson(const {
        'id': 10,
        'category_id': 13,
        'product_name': 'LUXIMOS',
        'name': 'BiLED PB1S',
        'subtitle': '1.5 Inch',
        'sku': 'PB1S',
        'price': 650000,
        'disc_price': 455000,
        'stock': 7,
        'stocks': [
          {'warehouse_id': 1, 'available_stock': 5},
          {'warehouse_id': 2, 'available_stock': 0},
        ],
      });
      expect(product.discountPercent, 30);
      expect(product.stockForWarehouse(1), 5);

      // PaymentCoreResponse (usecase/payment/dto.go)
      final va = MallPaymentSessionModel.fromJson(const {
        'orderNumber': 'ORD-77',
        'paymentType': 'bank_transfer',
        'grossAmount': '500000.00',
        'transactionStatus': 'pending',
        'vaNumbers': [
          {'bank': 'bni', 'vaNumber': '8277001'},
        ],
        'expiredAt': '2026-12-11T12:00:00+07:00',
      });
      expect(va.vaNumber, '8277001');
      expect(va.vaBank, 'bni');
      expect(va.amount, 500000);
      expect(va.expiresAt, isNotNull);
      expect(va.hasInstructions, isTrue);

      final qris = MallPaymentSessionModel.fromJson(const {
        'orderNumber': 'ORD-78',
        'paymentType': 'qris',
        'qrCodeUrl': 'https://api.midtrans.com/qris.png',
        'grossAmount': '10000',
      });
      expect(qris.qrImageUrl, 'https://api.midtrans.com/qris.png');
      expect(qris.expiresAt, isNull); // never invented

      const nothing = MallPaymentSessionModel(orderNumber: 'X', amount: 0, paymentType: '');
      expect(nothing.hasInstructions, isFalse);

      // PreviewOrderResponse (usecase/order/dto.go)
      final preview = MallOrderPreviewModel.fromJson(const {
        'subtotal': 1850000,
        'net_shipping_cost': 28000,
        'koin_discount': 0,
        'grand_total': 1878000,
        'max_koin_allowed': 1500,
        'shipping': {
          'courier_code': 'jnt',
          'courier_name': 'J&T',
          'service_type': 'EZ',
          'cost': 28000,
          'etd': '1-2',
          'status': 'AVAILABLE',
          'available_services': [
            {'courier_code': 'jnt', 'service_type': 'EZ', 'price': 28000, 'is_available': true},
            {'courier_code': 'sicepat', 'service_type': 'BEST', 'price': 30000, 'is_available': false},
          ],
        },
        'stock_issues': [
          {'variant_name': 'BiLED', 'requested': 3, 'available': 1},
        ],
      });
      expect(preview.grandTotal, 1878000);
      expect(preview.selectedShipping?.courierCode, 'jnt');
      expect(preview.shippingOptions.length, 1); // unavailable service hidden
      expect(preview.stockIssues.single, contains('stok tersedia 1'));
      expect(preview.canCheckout, isFalse);

      const statuses = {
        'paid': MallPaymentStatus.paid,
        'settlement': MallPaymentStatus.paid,
        'confirmed': MallPaymentStatus.paid,
        'shipped': MallPaymentStatus.paid,
        'completed': MallPaymentStatus.paid,
        'expired': MallPaymentStatus.expired,
        'canceled': MallPaymentStatus.failed,
        'denied': MallPaymentStatus.failed,
        'refunded': MallPaymentStatus.failed,
        'pending': MallPaymentStatus.waiting,
      };
      statuses.forEach((raw, s) => expect(MallPaymentStatus.fromApi(raw), s, reason: raw));

      expect(MallOrderStatus.fromApi('pending'), MallOrderStatus.awaitingPayment);
      expect(MallOrderStatus.fromApi('shipped'), MallOrderStatus.shipping);
      expect(MallOrderStatus.fromApi('completed'), MallOrderStatus.completed);
      expect(MallOrderStatus.fromApi('cancelled'), MallOrderStatus.cancelled);
    });

    test('MallRepositoryImpl never fabricates fallback data on errors', () async {
      final ds = _StubRemoteDataSource()..shouldThrow = true;
      final repo = MallRepositoryImpl(ds);

      expect((await repo.getCarousels()).isLeft, isTrue);
      expect((await repo.getCategories()).isLeft, isTrue);
      expect((await repo.getWarehouses()).isLeft, isTrue);
      expect((await repo.getVariants(const MallCatalogQuery())).isLeft, isTrue);
      expect((await repo.getPaymentMethods()).isLeft, isTrue);
      expect(
        (await repo.previewOrder(const MallCheckoutRequest(items: [], addressId: 1))).isLeft,
        isTrue,
      );

      ds.shouldThrow = false;
      expect((await repo.getCarousels()).isRight, isTrue);
      expect(await repo.watchPaymentStatus('ORD-1').isEmpty, isTrue); // no stream wired
    });

    test('DataSource follows the Go backend contract (paths & payloads)', () async {
      final backend = _ContractBackend()
        ..responses['GET /address/warehouses'] = (
          200,
          {
            'data': [
              {'id': 1, 'name': 'Gudang Surabaya'},
            ],
          },
        )
        ..responses['GET /payment-methods'] = (
          200,
          {
            'data': [
              {'slug': 'qris', 'name': 'QRIS', 'category': 'qris'},
              {'slug': 'bni_va', 'name': 'BNI', 'category': 'va'},
            ],
          },
        )
        ..responses['POST /orders/preview'] = (
          200,
          {
            'data': {'subtotal': 1850000, 'grand_total': 1878000},
          },
        )
        ..responses['POST /orders'] = (
          201,
          {
            'data': {
              'order': {'order_number': 'ORD-9'},
              'paymentError': 'midtrans timeout',
            },
          },
        )
        ..responses['POST /payments/create'] = (
          200,
          {
            'data': {
              'orderNumber': 'ORD-9',
              'paymentType': 'qris',
              'qrCodeUrl': 'https://qr.test/ORD-9.png',
              'grossAmount': '1878000',
            },
          },
        )
        ..responses['GET /payments/ORD-9'] = (
          200,
          {
            'data': {'orderNumber': 'ORD-9', 'transactionStatus': 'settlement', 'status': 'paid'},
          },
        );
      final ds = MallRemoteDataSourceImpl(backend.client());

      expect((await ds.getWarehouses()).single.name, 'Gudang Surabaya');
      expect((await ds.getPaymentMethods()).map((m) => m.slug), ['qris', 'bni_va']);

      final request = MallCheckoutRequest(
        items: [CartItemEntity(id: 1, product: _sampleProducts.first, quantity: 2, warehouseName: 'S')],
        addressId: 7,
        warehouseId: 1,
        shipping: _jntReg,
        paymentMethodSlug: 'qris',
        useKoin: true,
        koinUsed: 500,
      );

      await ds.previewOrder(request);
      expect(backend.bodyOf('POST', '/orders/preview'), {
        'address_id': 7,
        'warehouse_id': 1,
        'courier_code': 'jnt',
        'service_type': 'EZ',
        'use_koin': true,
        'koin_used': 500,
        'items': [
          {'type': 'variant', 'id': 101, 'qty': 2},
        ],
      });

      final session = await ds.createOrderAndPayment(request);
      final order = backend.bodyOf('POST', '/orders');
      expect(order['payment_method'], 'qris');
      expect(order['variant_items'], [
        {'variant_id': 101, 'qty': 2},
      ]);
      expect(order.containsKey('shipping_cost'), isFalse); // no client-computed prices
      expect(backend.bodyOf('POST', '/payments/create'), {
        'orderNumber': 'ORD-9',
        'paymentMethod': 'qris',
      });
      expect(session.qrImageUrl, 'https://qr.test/ORD-9.png');

      final payment = await ds.getPayment('ORD-9');
      expect(payment.status, MallPaymentStatus.paid);
    });

    test('createOrderAndPayment fails loudly when no payment instructions exist', () async {
      final backend = _ContractBackend()
        ..responses['POST /orders'] = (
          201,
          {
            'data': {
              'order': {'order_number': 'ORD-10'},
            },
          },
        )
        ..responses['POST /payments/create'] = (
          400,
          {'message': 'invalid payment method'},
        );
      final repo = MallRepositoryImpl(MallRemoteDataSourceImpl(backend.client()));
      final result = await repo.createOrderAndPayment(
        MallCheckoutRequest(
          items: [CartItemEntity(id: 1, product: _sampleProducts.first, warehouseName: 'S')],
          addressId: 1,
          shipping: _jntReg,
          paymentMethodSlug: 'qris',
        ),
      );
      expect(result.isLeft, isTrue);
    });
  });

  group('Fase 4 — MallBloc, MallCheckoutBloc, MallProductDetailBloc & MallPaymentBloc', () {
    test('MallBloc starts with empty cart, loads the catalog, manages cart & tracking', () async {
      final repo = _FakeMallRepository();
      final bloc = _makeMallBloc(repo);
      addTearDown(bloc.close);

      bloc.add(const InitMallEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.status, MallStatus.loaded);
      expect(bloc.state.cartItems, isEmpty);
      expect(bloc.state.selectedWarehouse?.id, 1);
      expect(bloc.state.products.map((p) => p.id), [101, 102, 103]);

      bloc.add(AddToCartEvent(product: _sampleProducts.first));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.cartSelectedSubtotal, 1850000);

      bloc
        ..add(const RemoveSelectedCartItemsEvent())
        ..add(const TrackMallShipmentEvent('JT882910293'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.cartItems, isEmpty);
      expect(bloc.state.shipmentTracking?.courier, 'J&T Express');
    });

    test('MallCheckoutBloc: totals come from preview, re-preview on courier & koin, submit', () async {
      final repo = _FakeMallRepository();
      final bloc = _makeCheckoutBloc(repo);
      addTearDown(bloc.close);
      final items = [
        CartItemEntity(id: 1, product: _sampleProducts.first, warehouseName: 'S'),
      ];

      bloc.add(StartMallCheckoutEvent(items: items, addressId: null));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, MallCheckoutStatus.needsAddress);
      expect(repo.previewRequests, isEmpty);

      bloc.add(StartMallCheckoutEvent(items: items, addressId: 1, warehouseId: 1, availableKoin: 2450));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, MallCheckoutStatus.ready);
      expect(bloc.state.selectedPaymentSlug, 'qris');
      expect(bloc.state.preview?.grandTotal, 1878000);
      expect(bloc.state.canSubmit, isTrue);

      bloc.add(const SelectMallShippingEvent(_jneYes));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(repo.previewRequests.last.shipping, _jneYes);
      expect(bloc.state.preview?.grandTotal, 1850000 + 45000);

      bloc.add(const ToggleMallKoinEvent(true));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(repo.previewRequests.last.useKoin, isTrue);
      expect(repo.previewRequests.last.koinUsed, 2000); // capped by max_koin_allowed
      expect(bloc.state.preview?.koinDiscount, 24500);

      bloc
        ..add(const SelectMallPaymentMethodEvent('bni_va'))
        ..add(const SubmitMallCheckoutEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, MallCheckoutStatus.paymentReady);
      expect(bloc.state.paymentSession, _qrisSession);
    });

    test('MallCheckoutBloc reports preview and checkout failures', () async {
      final repo = _FakeMallRepository()..failPreview = true;
      final bloc = _makeCheckoutBloc(repo);
      addTearDown(bloc.close);
      final items = [
        CartItemEntity(id: 1, product: _sampleProducts.first, warehouseName: 'S'),
      ];
      bloc.add(StartMallCheckoutEvent(items: items, addressId: 1));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, MallCheckoutStatus.error);
      expect(bloc.state.errorMessage, 'Ongkir belum dapat dihitung.');

      repo
        ..failPreview = false
        ..failCheckout = true;
      bloc.add(StartMallCheckoutEvent(items: items, addressId: 1));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      bloc.add(const SubmitMallCheckoutEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, MallCheckoutStatus.ready);
      expect(bloc.state.errorMessage, 'Checkout gagal diproses.');
    });

    test('MallProductDetailBloc loads detail + reviews and switches variants', () async {
      final repo = _FakeMallRepository();
      final bloc = MallProductDetailBloc(
        getDetailUseCase: GetMallProductDetailUseCase(repo),
        getReviewsUseCase: GetMallProductReviewsUseCase(repo),
      );
      addTearDown(bloc.close);

      bloc.add(const LoadMallProductDetailEvent(productId: 101));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, MallProductDetailStatus.loaded);
      expect(bloc.state.reviews.length, 1);
      expect(bloc.state.activePrice, 1850000);

      bloc
        ..add(const SelectProductVariantEvent(1))
        ..add(const ChangeProductQuantityEvent(3));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.activePrice, 1950000);
      expect(bloc.state.quantity, 3);
    });

    test('MallPaymentBloc: live updates, fetch for "Bayar Sekarang", unavailable & stream failure', () async {
      final repo = _FakeMallRepository()..nextPaymentStatus = MallPaymentStatus.waiting;
      addTearDown(repo.dispose);

      final live = _makePaymentBloc(repo)
        ..add(const StartMallPaymentWatchEvent('ORD-2026-0901', session: _qrisSession));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(live.state.loadStatus, MallPaymentLoadStatus.ready);
      expect(live.state.isLiveUpdating, isTrue);
      repo.paymentStatuses.add(MallPaymentStatus.paid);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(live.state.status, MallPaymentStatus.paid);

      repo.paymentStatuses.addError(const ServerFailure('Sesi berakhir. Silakan masuk kembali.'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(live.state.isLiveUpdating, isFalse);
      expect(live.state.errorMessage, 'Sesi berakhir. Silakan masuk kembali.');
      await live.close();
      expect(repo.stopped, isTrue);

      // "Bayar Sekarang": only the order number is known → real instructions are fetched.
      final fetched = _makePaymentBloc(repo)..add(const StartMallPaymentWatchEvent('INV-2026-1002'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fetched.state.session?.vaNumber, '8277000123456');
      repo.nextPaymentStatus = MallPaymentStatus.expired;
      fetched.add(const CheckMallPaymentStatusEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fetched.state.status, MallPaymentStatus.expired);
      await fetched.close();

      repo.failPaymentLookup = true;
      final missing = _makePaymentBloc(repo)..add(const StartMallPaymentWatchEvent('ORD-X'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(missing.state.loadStatus, MallPaymentLoadStatus.unavailable);
      expect(missing.state.session, isNull); // no fabricated QR
      await missing.close();
    });
  });

  group('Fase 4 — Mall Screens Widget & Responsiveness Tests', () {
    for (final (viewport, textScale) in const [
      (Size(360, 640), 1.0),
      (Size(360, 640), 1.4),
      (Size(390, 844), 1.0),
      (Size(768, 1024), 1.0),
    ]) {
      testWidgets(
        'Landing, Category, PDP, Cart, Checkout, Payment, Orders render cleanly at '
        '${viewport.width.toInt()}x${viewport.height.toInt()}, ${textScale}x text',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final repo = _FakeMallRepository();
          addTearDown(repo.dispose);
          final mallBloc = _makeMallBloc(repo)..add(const InitMallEvent());
          final profileBloc = _makeProfileBloc();
          final checkoutBloc = _makeCheckoutBloc(repo);
          final detailBloc = MallProductDetailBloc(
            getDetailUseCase: GetMallProductDetailUseCase(repo),
            getReviewsUseCase: GetMallProductReviewsUseCase(repo),
          )..add(LoadMallProductDetailEvent(productId: 101, initialProduct: _sampleProducts.first));
          final paymentBloc = _makePaymentBloc(repo)
            ..add(const StartMallPaymentWatchEvent('ORD-2026-0901', session: _qrisSession));
          addTearDown(mallBloc.close);
          addTearDown(profileBloc.close);
          addTearDown(checkoutBloc.close);
          addTearDown(detailBloc.close);
          addTearDown(paymentBloc.close);

          Widget wrap(Widget child) => MultiBlocProvider(
                providers: [
                  BlocProvider.value(value: mallBloc),
                  BlocProvider.value(value: profileBloc),
                  BlocProvider.value(value: checkoutBloc),
                  BlocProvider.value(value: detailBloc),
                  BlocProvider.value(value: paymentBloc),
                ],
                child: MaterialApp(theme: AppTheme.lightTheme, home: child),
              );

          await tester.pumpWidget(wrap(const MallLandingScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Nine Mall Official Store'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('FLASH SALE NINE MALL'),
            300,
            scrollable: find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            wrap(const MallCategoryScreen(categoryId: 13, args: MallCategoryArgs(title: 'BiLED Pro'))),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Stok Tersedia'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrap(const MallProductDetailScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('+ Keranjang'), findsOneWidget);
          expect(find.text('Booking Pasang'), findsOneWidget);
          expect(tester.takeException(), isNull);

          mallBloc.add(AddToCartEvent(product: _sampleProducts.first));
          await tester.pumpWidget(wrap(const MallCartScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Keranjang Belanja'), findsOneWidget);
          expect(find.textContaining('Gunakan N-Coins'), findsNothing); // decided at checkout
          expect(find.text('+ Pasang di Bengkel Nine'), findsNothing); // not supported by backend
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrap(const MallCheckoutScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Checkout Pengiriman'), findsOneWidget);
          expect(find.text('J&T Express EZ'), findsOneWidget);
          expect(find.text('Ambil / Pasang di Cabang Bengkel'), findsNothing);
          expect(find.text('Packing Kayu Pengaman'), findsNothing);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrap(const MallPaymentSseScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Pembayaran Pesanan'), findsOneWidget);
          expect(find.text('Cek Status Pembayaran'), findsOneWidget);
          expect(find.text('QRIS STANDAR NASIONAL'), findsNothing);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrap(withAccountActions(const OrderHistoryScreen())));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Riwayat Pesanan'), findsOneWidget);
          expect(find.text('Dalam Pengiriman'), findsOneWidget);
          expect(find.text('Menunggu Bayar'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Payment screen shows a VA number and an honest error when unavailable',
        (tester) async {
      final repo = _FakeMallRepository()..nextPaymentStatus = MallPaymentStatus.waiting;
      addTearDown(repo.dispose);
      final va = _makePaymentBloc(repo)..add(const StartMallPaymentWatchEvent('INV-2026-1002'));
      addTearDown(va.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(value: va, child: const MallPaymentSseScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('8277000123456'), findsOneWidget);
      expect(find.text('Salin Nomor Virtual Account'), findsOneWidget);

      repo.failPaymentLookup = true;
      final missing = _makePaymentBloc(repo)..add(const StartMallPaymentWatchEvent('ORD-X'));
      addTearDown(missing.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(value: missing, child: const MallPaymentSseScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Instruksi Pembayaran Belum Tersedia'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('End-to-end Cart -> Checkout -> Payment navigation flow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _FakeMallRepository();
      addTearDown(repo.dispose);
      final mallBloc = _makeMallBloc(repo)
        ..add(const InitMallEvent())
        ..add(AddToCartEvent(product: _sampleProducts.first));
      final profileBloc = _makeProfileBloc();
      addTearDown(mallBloc.close);
      addTearDown(profileBloc.close);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
          GoRoute(
            path: RouteNames.mallCheckout,
            builder: (_, _) => BlocProvider(
              create: (_) => _makeCheckoutBloc(repo),
              child: const MallCheckoutScreen(),
            ),
          ),
          GoRoute(
            path: RouteNames.mallPayment,
            builder: (_, state) {
              final extra = state.extra;
              return BlocProvider(
                create: (_) => _makePaymentBloc(repo)
                  ..add(
                    StartMallPaymentWatchEvent(
                      state.pathParameters['orderId'] ?? '',
                      session: extra is MallPaymentSessionEntity ? extra : null,
                    ),
                  ),
                child: const MallPaymentSseScreen(),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: mallBloc),
            BlocProvider.value(value: profileBloc),
          ],
          child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      unawaited(router.push(RouteNames.mallCheckout));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.ensureVisible(find.text('Bayar Sekarang'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Bayar Sekarang'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Pembayaran Pesanan'), findsOneWidget);
      expect(find.text('ORD-2026-0901'), findsWidgets);
      expect(mallBloc.state.cartItems, isEmpty); // paid items left the cart
    });
  });
}
