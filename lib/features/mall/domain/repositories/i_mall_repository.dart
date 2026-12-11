import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mall_entities.dart';

abstract class IMallRepository {
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels();
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories();
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses();
  Future<Either<Failure, List<MallProductEntity>>> getVariants({
    int? categoryId,
    String? search,
    int? warehouseId,
    int limit = 20,
    int page = 1,
  });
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
