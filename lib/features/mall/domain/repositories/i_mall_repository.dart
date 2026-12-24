import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mall_entities.dart';

/// Server-side cart of the signed-in customer; guests keep theirs on the device.
abstract class IMallCartRepository {
  Future<Either<Failure, List<CartItemEntity>>> getCart();
  Future<Either<Failure, void>> addToCart(CartItemEntity item);
  Future<Either<Failure, void>> updateQuantity(int cartId, int quantity);
  Future<Either<Failure, void>> setChecked(int cartId, {required bool isChecked});
  Future<Either<Failure, void>> remove(int cartId);
}

abstract class IMallRepository {
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels();
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories();
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses();
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query);
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights();
  Future<Either<Failure, MallProductEntity>> getVariantDetail(
    int id, {
    int? warehouseId,
  });
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  });
  Future<Either<Failure, List<MallVideoEntity>>> getVideos();
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers();
  Future<Either<Failure, List<MallProductReviewEntity>>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  });
  Future<Either<Failure, List<MallPaymentMethodEntity>>> getPaymentMethods();
  Future<Either<Failure, MallOrderPreviewEntity>> previewOrder(MallCheckoutRequest request);
  Future<Either<Failure, MallPaymentSessionEntity>> createOrderAndPayment(
    MallCheckoutRequest request,
  );
  Future<Either<Failure, MallPaymentSessionEntity>> getPayment(String orderNumber);

  /// Real-time status (SSE). Errors are delivered as [Failure] stream errors.
  Stream<MallPaymentStatus> watchPaymentStatus(String orderNumber);
  void stopWatchingPayment();
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(
    String awbOrOrderNumber,
  );
}
