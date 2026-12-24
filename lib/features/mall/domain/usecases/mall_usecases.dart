import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mall_entities.dart';
import '../repositories/i_mall_repository.dart';

class MallHomeData {
  final List<MallCarouselEntity> carousels;
  final List<MallCategoryEntity> categories;
  final List<MallWarehouseEntity> warehouses;
  final MallWarehouseEntity? activeWarehouse;

  /// First page of the full catalog.
  final MallCatalogPage catalog;
  final List<MallProductEntity> newArrivals;
  final List<MallProductEntity> popularProducts;
  final List<MallHighlightEntity> highlights;
  final List<MallProductEntity> flashSaleProducts;
  final List<MallVideoEntity> videos;
  final List<MallVoucherEntity> vouchers;

  const MallHomeData({
    required this.carousels,
    required this.categories,
    this.warehouses = const [],
    this.activeWarehouse,
    required this.catalog,
    this.newArrivals = const [],
    this.popularProducts = const [],
    this.highlights = const [],
    this.flashSaleProducts = const [],
    this.videos = const [],
    this.vouchers = const [],
  });
}

class GetMallHomeDataParams {
  final int? warehouseId;

  const GetMallHomeDataParams({this.warehouseId});
}

/// Loads the Mall home. Only the products wait for the warehouse list, because
/// their stock depends on the active warehouse; everything else runs in parallel.
class GetMallHomeDataUseCase implements UseCase<MallHomeData, NoParams> {
  final IMallRepository repository;

  GetMallHomeDataUseCase(this.repository);

  @override
  Future<Either<Failure, MallHomeData>> call(NoParams params) =>
      execute(const GetMallHomeDataParams());

  Future<Either<Failure, MallHomeData>> execute(GetMallHomeDataParams params) async {
    final content = (
      repository.getCarousels(),
      repository.getCategories(),
      repository.getHighlights(),
      repository.getVideos(),
      repository.getVouchers(),
    ).wait;
    final warehouses = _orEmpty(await repository.getWarehouses());
    final active = warehouses.where((w) => w.id == params.warehouseId).firstOrNull ??
        warehouses.firstOrNull;
    final warehouseId = active?.id ?? params.warehouseId;

    final (catalogResult, newResult, popularResult, flashResult) = await (
      repository.getVariants(MallCatalogQuery(warehouseId: warehouseId)),
      repository.getVariants(
        MallCatalogQuery(
          warehouseId: warehouseId,
          newestFirst: true,
          inStockOnly: true,
          excludeFlashSale: true,
          limit: 8,
        ),
      ),
      repository.getVariants(
        MallCatalogQuery(
          warehouseId: warehouseId,
          popularFirst: true,
          inStockOnly: true,
          excludeFlashSale: true,
          limit: 4,
        ),
      ),
      repository.getFlashSaleVariants(warehouseId: warehouseId),
    ).wait;
    final (carousels, categories, highlights, videos, vouchers) = await content;

    return catalogResult.fold(
      Either.left,
      (catalog) => Either.right(
        MallHomeData(
          carousels: _orEmpty(carousels),
          categories: _orEmpty(categories),
          warehouses: warehouses,
          activeWarehouse: active,
          catalog: catalog,
          newArrivals: newResult.fold((_) => const [], (page) => page.items),
          popularProducts: popularResult.fold((_) => const [], (page) => page.items),
          highlights: _orEmpty(highlights),
          flashSaleProducts: _orEmpty(flashResult),
          videos: _orEmpty(videos),
          vouchers: _orEmpty(vouchers),
        ),
      ),
    );
  }

  static List<T> _orEmpty<T>(Either<Failure, List<T>> result) =>
      result.fold((_) => <T>[], (list) => list);
}

/// One page of the catalog, filtered and sorted by the backend.
class GetMallCatalogUseCase implements UseCase<MallCatalogPage, MallCatalogQuery> {
  final IMallRepository repository;

  GetMallCatalogUseCase(this.repository);

  @override
  Future<Either<Failure, MallCatalogPage>> call(MallCatalogQuery params) =>
      repository.getVariants(params);
}

/// Cart actions of the signed-in customer.
class MallCartUseCases {
  final IMallCartRepository repository;

  MallCartUseCases(this.repository);

  Future<Either<Failure, List<CartItemEntity>>> load() => repository.getCart();
  Future<Either<Failure, void>> add(CartItemEntity item) => repository.addToCart(item);
  Future<Either<Failure, void>> updateQuantity(int cartId, int quantity) =>
      repository.updateQuantity(cartId, quantity);
  Future<Either<Failure, void>> setChecked(int cartId, {required bool isChecked}) =>
      repository.setChecked(cartId, isChecked: isChecked);
  Future<Either<Failure, void>> remove(int cartId) => repository.remove(cartId);
}

class GetMallProductDetailParams {
  final int productId;
  final int? warehouseId;

  const GetMallProductDetailParams({
    required this.productId,
    this.warehouseId,
  });
}

class GetMallProductDetailUseCase
    implements UseCase<MallProductEntity, GetMallProductDetailParams> {
  final IMallRepository repository;

  GetMallProductDetailUseCase(this.repository);

  @override
  Future<Either<Failure, MallProductEntity>> call(
    GetMallProductDetailParams params,
  ) {
    return repository.getVariantDetail(
      params.productId,
      warehouseId: params.warehouseId,
    );
  }
}

class GetMallProductReviewsUseCase
    implements UseCase<List<MallProductReviewEntity>, String> {
  final IMallRepository repository;

  GetMallProductReviewsUseCase(this.repository);

  @override
  Future<Either<Failure, List<MallProductReviewEntity>>> call(String slug) {
    return repository.getVariantReviews(slug);
  }
}

class GetMallPaymentMethodsUseCase implements UseCase<List<MallPaymentMethodEntity>, NoParams> {
  final IMallRepository repository;

  GetMallPaymentMethodsUseCase(this.repository);

  @override
  Future<Either<Failure, List<MallPaymentMethodEntity>>> call(NoParams params) =>
      repository.getPaymentMethods();
}

/// Server-side price breakdown & courier options (`POST /orders/preview`).
class PreviewMallOrderUseCase implements UseCase<MallOrderPreviewEntity, MallCheckoutRequest> {
  final IMallRepository repository;

  PreviewMallOrderUseCase(this.repository);

  @override
  Future<Either<Failure, MallOrderPreviewEntity>> call(MallCheckoutRequest params) =>
      repository.previewOrder(params);
}

class CreateMallOrderUseCase
    implements UseCase<MallPaymentSessionEntity, MallCheckoutRequest> {
  final IMallRepository repository;

  CreateMallOrderUseCase(this.repository);

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> call(MallCheckoutRequest params) {
    if (params.paymentMethodSlug == null || params.shipping == null) {
      return Future.value(
        Either.left(const ValidationFailure('Pilih metode pengiriman dan pembayaran.')),
      );
    }
    return repository.createOrderAndPayment(params);
  }
}

/// Real payment instructions & status for an order (`GET /payments/:orderNumber`).
class GetMallPaymentUseCase implements UseCase<MallPaymentSessionEntity, String> {
  final IMallRepository repository;

  GetMallPaymentUseCase(this.repository);

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> call(String orderNumber) =>
      repository.getPayment(orderNumber);
}

class WatchMallPaymentUseCase {
  final IMallRepository repository;

  WatchMallPaymentUseCase(this.repository);

  Stream<MallPaymentStatus> call(String orderNumber) =>
      repository.watchPaymentStatus(orderNumber);

  void stop() => repository.stopWatchingPayment();
}

class TrackMallShipmentUseCase
    implements UseCase<MallShipmentTrackingEntity, String> {
  final IMallRepository repository;

  TrackMallShipmentUseCase(this.repository);

  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> call(
    String awbOrOrderNumber,
  ) {
    return repository.trackShipment(awbOrOrderNumber);
  }
}
