import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/mall_entities.dart';
import '../models/mall_models.dart';

abstract class IMallRemoteDataSource {
  Future<List<MallCarouselModel>> getCarousels();
  Future<List<MallCategoryModel>> getCategories();
  Future<List<MallWarehouseModel>> getWarehouses();
  Future<List<MallProductModel>> getVariants({
    int? categoryId,
    String? search,
    int? warehouseId,
    int limit = 20,
    int page = 1,
  });
  Future<MallProductModel> getVariantDetail(int id, {int? warehouseId});
  Future<List<MallProductModel>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  });
  Future<List<MallVideoModel>> getVideos();
  Future<List<MallVoucherModel>> getVouchers();
  Future<List<MallProductReviewModel>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  });
  Future<List<MallPaymentMethodModel>> getPaymentMethods();
  Future<MallOrderPreviewModel> previewOrder(MallCheckoutRequest request);
  Future<MallPaymentSessionModel> createOrderAndPayment(
    MallCheckoutRequest request,
  );
  Future<MallPaymentSessionModel> getPayment(String orderNumber);
  Future<MallShipmentTrackingModel> trackShipment(String awbOrOrderNumber);
}

class MallRemoteDataSourceImpl implements IMallRemoteDataSource {
  final ApiClient apiClient;

  MallRemoteDataSourceImpl(this.apiClient);

  List<Map<String, dynamic>> _extractList(Map<String, dynamic>? body) {
    final raw = body?['data'];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    if (raw is Map<String, dynamic>) {
      final nested = raw['items'] ?? raw['reviews'] ?? raw['data'];
      if (nested is List) {
        return nested.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  @override
  Future<List<MallCarouselModel>> getCarousels() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallCarousels,
      queryParameters: const {'type': 'home'},
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallCarouselModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat carousel mall.');
  }

  @override
  Future<List<MallCategoryModel>> getCategories() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallCategories,
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallCategoryModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat kategori produk mall.');
  }

  @override
  Future<List<MallWarehouseModel>> getWarehouses() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallWarehouses,
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data)
          .map(MallWarehouseModel.fromJson)
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat daftar gudang mall.');
  }

  @override
  Future<List<MallProductModel>> getVariants({
    int? categoryId,
    String? search,
    int? warehouseId,
    int limit = 20,
    int page = 1,
  }) async {
    final params = <String, dynamic>{
      'limit': limit,
      'page': page,
    };
    if (categoryId != null && categoryId > 0) {
      params['category_id'] = categoryId;
    }
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }
    if (warehouseId != null && warehouseId > 0) {
      params['warehouse_id'] = warehouseId;
    }

    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.variants,
      queryParameters: params,
    );

    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallProductModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat daftar produk mall.');
  }

  @override
  Future<MallProductModel> getVariantDetail(int id, {int? warehouseId}) async {
    final params = <String, dynamic>{};
    if (warehouseId != null && warehouseId > 0) {
      params['warehouse_id'] = warehouseId;
    }

    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallVariantDetail(id),
      queryParameters: params.isEmpty ? null : params,
    );
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return MallProductModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal memuat detail produk mall.');
  }

  @override
  Future<List<MallProductModel>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async {
    final params = <String, dynamic>{
      'type': 'variant',
      'limit': limit,
    };
    if (warehouseId != null && warehouseId > 0) {
      params['warehouse_id'] = warehouseId;
    }

    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallFlashItems,
      queryParameters: params,
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallProductModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat promo flash sale.');
  }

  @override
  Future<List<MallVideoModel>> getVideos() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallVideos,
      queryParameters: const {'type': 'home'},
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallVideoModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat video produk mall.');
  }

  @override
  Future<List<MallVoucherModel>> getVouchers() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallVouchers,
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallVoucherModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat voucher mall.');
  }

  @override
  Future<List<MallProductReviewModel>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) async {
    if (slug.trim().isEmpty) return const [];
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallVariantReviews(slug),
      queryParameters: {'page': page, 'limit': limit},
    );
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data)
          .map(MallProductReviewModel.fromJson)
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat ulasan produk.');
  }

  @override
  Future<List<MallPaymentMethodModel>> getPaymentMethods() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiEndpoints.mallPaymentMethods);
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data)
          .map(MallPaymentMethodModel.fromJson)
          .where((m) => m.slug.isNotEmpty)
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat metode pembayaran.');
  }

  /// Shared by preview & create (backend `PreviewOrderRequest` / `CreateOrderRequest`).
  static Map<String, dynamic> _orderBase(MallCheckoutRequest r) => {
        'address_id': r.addressId,
        'warehouse_id': ?r.warehouseId,
        'courier_code': ?r.shipping?.courierCode,
        'service_type': ?r.shipping?.serviceType,
        'use_koin': r.useKoin,
        if (r.useKoin) 'koin_used': r.koinUsed,
      };

  static Map<String, dynamic> previewPayload(MallCheckoutRequest r) => {
        ..._orderBase(r),
        'items': [
          for (final i in r.items) {'type': 'variant', 'id': i.product.id, 'qty': i.quantity},
        ],
      };

  static Map<String, dynamic> createOrderPayload(MallCheckoutRequest r) => {
        ..._orderBase(r),
        'payment_method': r.paymentMethodSlug,
        'variant_items': [
          for (final i in r.items) {'variant_id': i.product.id, 'qty': i.quantity},
        ],
      };

  @override
  Future<MallOrderPreviewModel> previewOrder(MallCheckoutRequest request) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallOrderPreview,
      data: previewPayload(request),
    );
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return MallOrderPreviewModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal menghitung ringkasan pesanan.');
  }

  /// `POST /orders` may already return `payment`; otherwise the payment is
  /// created with `POST /payments/create`. Any failure is reported — the app
  /// never shows payment instructions it did not receive from the backend.
  @override
  Future<MallPaymentSessionModel> createOrderAndPayment(
    MallCheckoutRequest request,
  ) async {
    final orderResponse = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallOrders,
      data: createOrderPayload(request),
    );
    final data = orderResponse.data?['data'];
    final order = data is Map<String, dynamic> ? data['order'] : null;
    final orderNumber = order is Map<String, dynamic> ? order['order_number']?.toString() ?? '' : '';
    if ((orderResponse.statusCode != 200 && orderResponse.statusCode != 201) ||
        orderNumber.isEmpty) {
      throw const ServerException(message: 'Gagal membuat pesanan Nine Mall.');
    }

    final embedded = (data as Map<String, dynamic>)['payment'];
    if (embedded is Map<String, dynamic>) {
      final session = MallPaymentSessionModel.fromJson(embedded);
      if (session.hasInstructions) return session;
    }

    final paymentResponse = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallCreatePayment,
      data: {'orderNumber': orderNumber, 'paymentMethod': request.paymentMethodSlug},
    );
    final payment = paymentResponse.data?['data'];
    if ((paymentResponse.statusCode == 200 || paymentResponse.statusCode == 201) &&
        payment is Map<String, dynamic>) {
      final session = MallPaymentSessionModel.fromJson(payment);
      if (session.hasInstructions) return session;
    }
    throw ServerException(
      message: 'Pesanan $orderNumber dibuat, tetapi instruksi pembayaran belum tersedia. '
          'Silakan bayar dari Riwayat Pesanan.',
    );
  }

  @override
  Future<MallPaymentSessionModel> getPayment(String orderNumber) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.mallPaymentByOrder(orderNumber),
    );
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return MallPaymentSessionModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal memuat instruksi pembayaran.');
  }

  @override
  Future<MallShipmentTrackingModel> trackShipment(
    String awbOrOrderNumber,
  ) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallShipmentTracking,
      data: {'awb_number': awbOrOrderNumber.trim()},
    );
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return MallShipmentTrackingModel.fromJson(data);
    }
    throw const ServerException(
      message: 'Nomor resi tidak ditemukan atau belum tercatat di ekspedisi.',
    );
  }
}
