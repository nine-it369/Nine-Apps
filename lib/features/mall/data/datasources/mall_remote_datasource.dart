import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/mall_entities.dart';
import '../models/mall_models.dart';

abstract class IMallRemoteDataSource {
  Future<List<MallCarouselModel>> getCarousels();
  Future<List<MallCategoryModel>> getCategories();
  Future<List<MallWarehouseModel>> getWarehouses();
  Future<MallCatalogPage> getVariants(MallCatalogQuery query);
  Future<List<MallHighlightModel>> getHighlights();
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

  /// Cart of the signed-in customer (`/carts`).
  Future<List<MallCartItemModel>> getCart();
  Future<void> addToCart(CartItemEntity item);
  Future<void> updateCartQuantity(int cartId, int quantity);
  Future<void> setCartChecked(int cartId, {required bool isChecked});
  Future<void> removeCartItem(int cartId);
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
      return _extractList(response.data).expand(MallCarouselModel.listFromJson).toList();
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
  Future<MallCatalogPage> getVariants(MallCatalogQuery query) async {
    final search = query.search.trim();
    final sort = switch (query.sort) {
      MallSortOption.lowestPrice => 'price_asc',
      MallSortOption.highestPrice => 'price_desc',
      _ when query.popularFirst => 'popular',
      _ when query.newestFirst => 'newest',
      _ => null,
    };
    final warehouseId = query.warehouseId ?? 0;
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.variants,
      queryParameters: {
        'page': query.page,
        'limit': query.limit,
        if (query.categoryIds.isNotEmpty) 'category_ids': query.categoryIds.join(','),
        if (search.isNotEmpty) 'search': search,
        if (warehouseId > 0) 'warehouse_id': warehouseId,
        if (query.inStockOnly || query.sort == MallSortOption.inStock) 'in_stock': true,
        if (query.excludeFlashSale) 'exclude_flash_sale': true,
        'sort': ?sort,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final items = _extractList(response.data).map(MallProductModel.fromJson).toList();
      final meta = response.data?['meta'];
      final total = meta is Map ? (meta['total_data'] as num?)?.toInt() : null;
      final pages = meta is Map ? (meta['total_page'] as num?)?.toInt() : null;
      return MallCatalogPage(
        items: items,
        total: total ?? items.length,
        hasMore: pages != null && query.page < pages,
      );
    }
    throw const ServerException(message: 'Gagal memuat daftar produk mall.');
  }

  @override
  Future<List<MallHighlightModel>> getHighlights() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiEndpoints.mallHighlights);
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data)
          .map(MallHighlightModel.fromJson)
          .whereType<MallHighlightModel>()
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat produk pilihan.');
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
        for (final v in r.vouchers)
          (v.isShipping ? 'shipping_voucher_code' : 'voucher_code'): v.code,
      };

  static Map<String, dynamic> previewPayload(MallCheckoutRequest r) => {
        ..._orderBase(r),
        'items': [
          for (final i in r.items)
            if (i.isPackage)
              {
                'type': 'package',
                'id': i.packageId,
                'qty': i.quantity,
                if (i.packageItems.isNotEmpty) 'items': _packageItems(i, i.quantity),
              }
            else
              {'type': 'variant', 'id': i.variantId, 'qty': i.quantity},
        ],
      };

  static List<Map<String, dynamic>> _packageItems(CartItemEntity item, int packageQty) => [
        for (final p in item.packageItems)
          {
            'variant_id': p.variantId,
            'child_variant_id': ?p.childVariantId,
            'qty': p.quantity * packageQty,
          },
      ];

  /// Packages are sent twice, like the web shop: the priced package line and its
  /// products as variant lines pointing back to it.
  static Map<String, dynamic> createOrderPayload(MallCheckoutRequest r) {
    final packages = r.items.where((i) => i.isPackage).toList();
    return {
      ..._orderBase(r),
      'payment_method': r.paymentMethodSlug,
      'variant_items': [
        for (final i in r.items)
          if (!i.isPackage) {'variant_id': i.variantId, 'qty': i.quantity},
        for (final (index, package) in packages.indexed)
          for (final p in package.packageItems)
            {
              'variant_id': p.childVariantId ?? p.variantId,
              'qty': p.quantity * package.quantity,
              'package_id': package.packageId,
              'package_item_index': index,
            },
      ],
      if (packages.isNotEmpty)
        'package_items': [
          for (final p in packages) {'package_id': p.packageId, 'qty': p.quantity},
        ],
    };
  }

  static bool _isOk(int? status) => status != null && status >= 200 && status < 300;

  @override
  Future<List<MallCartItemModel>> getCart() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiEndpoints.mallActiveCart);
    if (response.statusCode == 200 && response.data != null) {
      return _extractList(response.data).map(MallCartItemModel.fromJson).toList();
    }
    throw const ServerException(message: 'Gagal memuat keranjang belanja.');
  }

  @override
  Future<void> addToCart(CartItemEntity item) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallCarts,
      data: item.isPackage
          ? {
              'package_id': item.packageId,
              'qty': item.quantity,
              if (item.packageItems.isNotEmpty) 'items': _packageItems(item, 1),
            }
          : {'variant_id': item.variantId, 'qty': item.quantity},
    );
    if (!_isOk(response.statusCode)) {
      throw const ServerException(message: 'Gagal menambahkan produk ke keranjang.');
    }
  }

  @override
  Future<void> updateCartQuantity(int cartId, int quantity) async {
    final response = await apiClient.patch<Map<String, dynamic>>(
      ApiEndpoints.mallCartItem(cartId),
      data: {'qty': quantity},
    );
    if (!_isOk(response.statusCode)) {
      throw const ServerException(message: 'Gagal mengubah jumlah produk.');
    }
  }

  @override
  Future<void> setCartChecked(int cartId, {required bool isChecked}) async {
    final response = await apiClient.patch<Map<String, dynamic>>(
      ApiEndpoints.mallCartToggle(cartId),
      data: {'is_checked': isChecked},
    );
    if (!_isOk(response.statusCode)) {
      throw const ServerException(message: 'Gagal memilih produk di keranjang.');
    }
  }

  @override
  Future<void> removeCartItem(int cartId) async {
    final response =
        await apiClient.delete<Map<String, dynamic>>(ApiEndpoints.mallCartItem(cartId));
    if (!_isOk(response.statusCode)) {
      throw const ServerException(message: 'Gagal menghapus produk dari keranjang.');
    }
  }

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
    final number = awbOrOrderNumber.trim();
    final isOrder = number.toUpperCase().startsWith('ORD');
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.mallShipmentTracking,
      data: isOrder ? {'orderNumber': number} : {'awb': number, 'courier': 'jnt'},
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
