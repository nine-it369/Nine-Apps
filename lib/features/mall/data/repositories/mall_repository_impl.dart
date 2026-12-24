import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/repositories/i_mall_repository.dart';
import '../datasources/mall_payment_sse_datasource.dart';
import '../datasources/mall_remote_datasource.dart';

class MallRepositoryImpl implements IMallRepository, IMallCartRepository {
  final IMallRemoteDataSource remoteDataSource;
  final IMallPaymentSseDataSource? paymentStream;

  MallRepositoryImpl(this.remoteDataSource, {this.paymentStream});

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function() action, {
    required String fallback,
  }) async {
    try {
      return Either.right(await action());
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }

  @override
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels() => _guard(
        remoteDataSource.getCarousels,
        fallback: 'Gagal memuat banner Nine Mall.',
      );

  @override
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories() => _guard(
        remoteDataSource.getCategories,
        fallback: 'Gagal memuat kategori produk.',
      );

  @override
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses() => _guard(
        remoteDataSource.getWarehouses,
        fallback: 'Gagal memuat daftar gudang pengiriman.',
      );

  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) => _guard(
        () => remoteDataSource.getVariants(query),
        fallback: 'Gagal memuat katalog produk Nine Mall.',
      );

  @override
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights() => _guard(
        remoteDataSource.getHighlights,
        fallback: 'Gagal memuat produk pilihan.',
      );

  @override
  Future<Either<Failure, List<CartItemEntity>>> getCart() => _guard(
        remoteDataSource.getCart,
        fallback: 'Gagal memuat keranjang belanja.',
      );

  @override
  Future<Either<Failure, void>> addToCart(CartItemEntity item) => _guard(
        () => remoteDataSource.addToCart(item),
        fallback: 'Gagal menambahkan produk ke keranjang.',
      );

  @override
  Future<Either<Failure, void>> updateQuantity(int cartId, int quantity) => _guard(
        () => remoteDataSource.updateCartQuantity(cartId, quantity),
        fallback: 'Gagal mengubah jumlah produk.',
      );

  @override
  Future<Either<Failure, void>> setChecked(int cartId, {required bool isChecked}) => _guard(
        () => remoteDataSource.setCartChecked(cartId, isChecked: isChecked),
        fallback: 'Gagal memilih produk di keranjang.',
      );

  @override
  Future<Either<Failure, void>> remove(int cartId) => _guard(
        () => remoteDataSource.removeCartItem(cartId),
        fallback: 'Gagal menghapus produk dari keranjang.',
      );

  @override
  Future<Either<Failure, MallProductEntity>> getVariantDetail(
    int id, {
    int? warehouseId,
  }) =>
      _guard(
        () => remoteDataSource.getVariantDetail(id, warehouseId: warehouseId),
        fallback: 'Gagal memuat detail produk.',
      );

  @override
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) =>
      _guard(
        () => remoteDataSource.getFlashSaleVariants(
          warehouseId: warehouseId,
          limit: limit,
        ),
        fallback: 'Gagal memuat promo flash sale.',
      );

  @override
  Future<Either<Failure, List<MallVideoEntity>>> getVideos() => _guard(
        remoteDataSource.getVideos,
        fallback: 'Gagal memuat galeri video produk.',
      );

  @override
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers() => _guard(
        remoteDataSource.getVouchers,
        fallback: 'Gagal memuat voucher belanja.',
      );

  @override
  Future<Either<Failure, List<MallProductReviewEntity>>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) =>
      _guard(
        () => remoteDataSource.getVariantReviews(slug, page: page, limit: limit),
        fallback: 'Gagal memuat ulasan produk.',
      );

  @override
  Future<Either<Failure, List<MallPaymentMethodEntity>>> getPaymentMethods() => _guard(
        remoteDataSource.getPaymentMethods,
        fallback: 'Gagal memuat metode pembayaran.',
      );

  @override
  Future<Either<Failure, MallOrderPreviewEntity>> previewOrder(MallCheckoutRequest request) =>
      _guard(
        () => remoteDataSource.previewOrder(request),
        fallback: 'Gagal menghitung ringkasan pesanan.',
      );

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> createOrderAndPayment(
    MallCheckoutRequest request,
  ) =>
      _guard(
        () => remoteDataSource.createOrderAndPayment(request),
        fallback: 'Gagal memproses pesanan dan pembayaran.',
      );

  @override
  Future<Either<Failure, MallPaymentSessionEntity>> getPayment(String orderNumber) => _guard(
        () => remoteDataSource.getPayment(orderNumber),
        fallback: 'Gagal memuat instruksi pembayaran.',
      );

  @override
  Stream<MallPaymentStatus> watchPaymentStatus(String orderNumber) {
    final source = paymentStream;
    if (source == null) return const Stream.empty();
    return source
        .subscribePayment(orderNumber)
        .where((e) => !e.isHeartbeat && !e.isConnected)
        .map((e) => e.status)
        .handleError(
          (Object error, StackTrace _) => throw mapExceptionToFailure(
            error,
            fallback: 'Status pembayaran belum dapat dipantau.',
          ),
        );
  }

  @override
  void stopWatchingPayment() => paymentStream?.unsubscribe();

  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(
    String awbOrOrderNumber,
  ) =>
      _guard(
        () => remoteDataSource.trackShipment(awbOrOrderNumber),
        fallback: 'Gagal melacak nomor resi pengiriman.',
      );
}
