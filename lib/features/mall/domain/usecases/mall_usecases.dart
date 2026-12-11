import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mall_entities.dart';
import '../repositories/i_mall_repository.dart';

class MallHomeData {
  final List<MallCarouselEntity> carousels;
  final List<MallCategoryEntity> categories;
  final List<MallWarehouseEntity> warehouses;
  final List<MallProductEntity> products;
  final List<MallProductEntity> flashSaleProducts;
  final List<MallVideoEntity> videos;
  final List<MallVoucherEntity> vouchers;

  const MallHomeData({
    required this.carousels,
    required this.categories,
    this.warehouses = const [],
    required this.products,
    this.flashSaleProducts = const [],
    this.videos = const [],
    this.vouchers = const [],
  });
}

class GetMallHomeDataParams {
  final int? warehouseId;

  const GetMallHomeDataParams({this.warehouseId});
}

/// Fetches Mall landing data in parallel (Agents.md: no sequential waterfall).
class GetMallHomeDataUseCase implements UseCase<MallHomeData, NoParams> {
  final IMallRepository repository;

  GetMallHomeDataUseCase(this.repository);

  @override
  Future<Either<Failure, MallHomeData>> call(NoParams params) =>
      execute(const GetMallHomeDataParams());

  Future<Either<Failure, MallHomeData>> execute(
    GetMallHomeDataParams params,
  ) async {
    final (
      carouselsResult,
      categoriesResult,
      warehousesResult,
      productsResult,
      flashResult,
      videosResult,
      vouchersResult,
    ) = await (
      repository.getCarousels(),
      repository.getCategories(),
      repository.getWarehouses(),
      repository.getVariants(limit: 24, warehouseId: params.warehouseId),
      repository.getFlashSaleVariants(warehouseId: params.warehouseId),
      repository.getVideos(),
      repository.getVouchers(),
    ).wait;

    return productsResult.fold(
      Either.left,
      (products) {
        final flashFromApi =
            flashResult.fold((_) => <MallProductEntity>[], (r) => r);
        final resolvedFlash = flashFromApi.isNotEmpty
            ? flashFromApi
            : products.where((p) => p.isFlashSale).toList();

        return Either.right(
          MallHomeData(
            carousels:
                carouselsResult.fold((_) => <MallCarouselEntity>[], (r) => r),
            categories:
                categoriesResult.fold((_) => <MallCategoryEntity>[], (r) => r),
            warehouses:
                warehousesResult.fold((_) => <MallWarehouseEntity>[], (r) => r),
            products: products,
            flashSaleProducts: resolvedFlash,
            videos: videosResult.fold((_) => <MallVideoEntity>[], (r) => r),
            vouchers:
                vouchersResult.fold((_) => <MallVoucherEntity>[], (r) => r),
          ),
        );
      },
    );
  }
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
