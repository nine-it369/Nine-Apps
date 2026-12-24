import 'dart:convert';
import '../../domain/entities/mall_entities.dart';

/// Files are referenced by Directus id, full URL or bundled asset path.
String mallAssetUrl(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty || value.startsWith('http') || value.startsWith('assets/')) return value;
  return 'https://directus.nine.co.id/assets/$value?format=webp&quality=80';
}

/// Videos are served untouched (no image transformation).
String mallVideoUrl(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty || value.startsWith('http') || value.startsWith('assets/')) return value;
  return 'https://directus.nine.co.id/assets/$value';
}

class MallCarouselModel extends MallCarouselEntity {
  const MallCarouselModel({
    required super.batchName,
    required super.imageUrl,
  });

  /// One batch holds several banners: `{"BatchName", "AssetIDs": [uuid]}`.
  static List<MallCarouselModel> listFromJson(Map<String, dynamic> json) {
    final batch = (json['BatchName'] ?? json['batch_name'] ?? 'banner').toString();
    final raw = json['AssetIDs'] ?? json['asset_ids'] ?? json['urls'] ?? json['image_url'];
    final assets = raw is List ? raw : [raw];
    return [
      for (final url in assets.map(mallAssetUrl))
        if (url.isNotEmpty) MallCarouselModel(batchName: batch, imageUrl: url),
    ];
  }
}

class MallCategoryModel extends MallCategoryEntity {
  const MallCategoryModel({
    required super.id,
    super.parentId,
    required super.name,
    required super.slug,
    super.imageUrl,
    super.children,
  });

  factory MallCategoryModel.fromJson(Map<String, dynamic> json) {
    final children = json['children'];
    return MallCategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      parentId: (json['parent_id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      imageUrl: mallAssetUrl(json['thumbnail_id']),
      children: children is List
          ? children.whereType<Map<String, dynamic>>().map(MallCategoryModel.fromJson).toList()
          : const [],
    );
  }
}

class MallWarehouseModel extends MallWarehouseEntity {
  const MallWarehouseModel({
    required super.id,
    required super.name,
    super.city,
    super.distanceText,
    super.isActive,
  });

  factory MallWarehouseModel.fromJson(Map<String, dynamic> json) {
    return MallWarehouseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ??
          json['warehouse_name'] as String? ??
          'Gudang Utama',
      city: json['city'] as String? ?? json['regency_name'] as String? ?? '',
      distanceText: json['distance_text'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

class MallProductVariantOptionModel extends MallProductVariantOptionEntity {
  const MallProductVariantOptionModel({
    required super.id,
    required super.name,
    super.sku,
    required super.price,
    required super.discPrice,
    super.stock,
    super.imageUrl,
    super.attributeLabel,
  });

  factory MallProductVariantOptionModel.fromJson(Map<String, dynamic> json) {
    final prices = _parsePrices(json);
    final attributes = json['attributes'];
    return MallProductVariantOptionModel(
      id: _toInt(json['variant_id'] ?? json['id']),
      name: json['name'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      price: prices.original,
      discPrice: prices.sell,
      stock: _toInt(json['stock'] ?? json['available_stock']),
      imageUrl: mallAssetUrl(_nonEmpty(json['image_url']) ?? json['thumbnail_id']),
      attributeLabel: attributes is Map
          ? attributes.values
              .map((v) => v?.toString().trim() ?? '')
              .where((v) => v.isNotEmpty)
              .join(' • ')
          : '',
    );
  }
}

/// `original_price` is the list price; the lowest of flash sale and discount
/// price (when set) is what the customer pays.
({int original, int sell}) _parsePrices(Map<String, dynamic> json) {
  final original = _toInt(json['original_price'] ?? json['price']);
  final candidates = [
    _toInt(json['flash_sale_price']),
    _toInt(json['disc_price'] ?? json['promo_price']),
  ].where((v) => v > 0);
  final sell = candidates.isEmpty ? original : candidates.reduce((a, b) => a < b ? a : b);
  return (original: original > 0 ? original : sell, sell: sell);
}

class MallProductReviewModel extends MallProductReviewEntity {
  const MallProductReviewModel({
    required super.id,
    required super.authorName,
    super.vehicleModel,
    required super.rating,
    required super.comment,
    super.createdAt,
  });

  factory MallProductReviewModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['created_at']?.toString();
    return MallProductReviewModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      authorName: json['customer_name'] as String? ??
          json['author_name'] as String? ??
          'Pelanggan Nine',
      vehicleModel: json['vehicle_model'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      comment: json['review_text'] as String? ??
          json['comment'] as String? ??
          '',
      createdAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
    );
  }
}

class MallVideoModel extends MallVideoEntity {
  const MallVideoModel({
    required super.id,
    required super.title,
    required super.description,
    required super.posterUrl,
    super.videoUrl,
  });

  factory MallVideoModel.fromJson(Map<String, dynamic> json) {
    return MallVideoModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      description: json['subtitle'] as String? ?? json['description'] as String? ?? '',
      posterUrl: mallAssetUrl(json['poster_url'] ?? json['thumbnail_url']),
      videoUrl: mallVideoUrl(json['video_url'] ?? json['url']),
    );
  }
}

class MallVoucherModel extends MallVoucherEntity {
  const MallVoucherModel({
    required super.code,
    required super.title,
    required super.subtitle,
    super.badgeLabel,
    required super.discountLabel,
    required super.discountUnit,
    super.minPurchase,
    super.maxDiscount,
    super.isShipping,
    super.validUntil,
  });

  factory MallVoucherModel.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String? ?? '';
    final type = (json['discountType'] ?? json['discount_type'] ?? 'fixed').toString().toLowerCase();
    final target = (json['targetType'] ?? json['target_type'] ?? 'all').toString().toLowerCase();
    final value = _toInt(json['discountValue'] ?? json['discount_value']);
    final isShipping = type.contains('ship') || target.contains('ship');

    final discountLabel = type.startsWith('percent')
        ? '$value%'
        : value >= 1000
            ? '${(value / 1000).round()}Rb'
            : value > 0
                ? 'Rp$value'
                : 'FREE';

    return MallVoucherModel(
      code: code,
      title: json['name'] as String? ?? json['title'] as String? ?? code,
      subtitle: json['description'] as String? ?? '',
      badgeLabel: isShipping
          ? 'ONGKIR'
          : switch (target) {
              'package' => 'SEMUA PAKET',
              'product' || 'variant' => 'SEMUA PRODUK',
              'custom' => 'PRODUK PILIHAN',
              _ => 'SEMUA BELANJA',
            },
      discountLabel: discountLabel,
      discountUnit: isShipping ? 'ONGKIR' : 'OFF',
      minPurchase: _toInt(json['minPurchase'] ?? json['min_purchase']),
      maxDiscount: _toInt(json['maxDiscount'] ?? json['max_discount']),
      isShipping: isShipping,
      validUntil: DateTime.tryParse(
        (json['endDate'] ?? json['end_date'] ?? '').toString(),
      )?.toLocal(),
    );
  }
}

class MallProductModel extends MallProductEntity {
  const MallProductModel({
    required super.id,
    required super.categoryId,
    required super.productName,
    required super.name,
    required super.subtitle,
    required super.sku,
    required super.price,
    required super.discPrice,
    super.installationPrice = 0,
    super.installationPricePromo = 0,
    super.thumbnailId,
    super.imageUrl,
    super.isFlashSale = false,
    super.slug = '',
    super.description = '',
    super.stock = 0,
    super.galleryUrls = const [],
    super.specs = const {},
    super.variants = const [],
    super.warehouseStocks = const {},
    super.rating = 0,
    super.reviewCount = 0,
    super.categoryName = '',
    super.flashSaleEndsAt,
  });

  factory MallProductModel.fromJson(Map<String, dynamic> json) {
    final prices = _parsePrices(json);
    final promotion = json['promotion'];
    final flashEnd = json['valid_until'] ??
        (promotion is Map ? promotion['valid_until'] : null);

    return MallProductModel(
      // `id` is the price row; only `variant_id` works on detail, cart and orders.
      id: _toInt(json['variant_id'] ?? json['item_id'] ?? json['id']),
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      productName: json['product_name'] as String? ??
          json['category_name'] as String? ??
          'Nine Autoseries',
      name: json['name'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      price: prices.original,
      discPrice: prices.sell,
      installationPrice: (json['installation_price'] as num?)?.toInt() ?? 0,
      installationPricePromo:
          (json['installation_price_promo'] as num?)?.toInt() ?? 0,
      thumbnailId: _nonEmpty(json['thumbnail_id']),
      imageUrl: _nonEmpty(mallAssetUrl(json['image_url'] ?? json['thumbnail_url'])),
      isFlashSale: json['is_flash_sale'] as bool? ?? _toInt(json['flash_sale_price']) > 0,
      categoryName: json['category_name'] as String? ?? '',
      flashSaleEndsAt: DateTime.tryParse(flashEnd?.toString() ?? '')?.toLocal(),
      slug: json['slug'] as String? ?? '',
      description: json['description'] as String? ??
          json['desc'] as String? ??
          json['short_desc'] as String? ??
          '',
      stock: (json['stock'] as num?)?.toInt() ??
          (json['available_stock'] as num?)?.toInt() ??
          0,
      galleryUrls: _parseGalleryUrls(json['gallery_urls'] ?? json['images']),
      specs: _parseSpecs(json['specs']),
      variants: _parseVariants(json['children'] ?? json['variants']),
      warehouseStocks: _parseWarehouseStocks(json['stocks']),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
    );
  }

  static List<String> _parseGalleryUrls(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) {
          if (e is String) return mallAssetUrl(e);
          if (e is Map<String, dynamic>) {
            return e['url'] as String? ?? e['image_url'] as String? ?? '';
          }
          return '';
        })
        .where((url) => url.isNotEmpty)
        .toList();
  }

  /// Sent as a JSON string: `[{"label": "Power", "value": "50 Watt"}]`.
  static Map<String, String> _parseSpecs(Object? source) {
    var raw = source;
    if (raw is String) {
      try {
        raw = jsonDecode(raw);
      } on FormatException {
        return const {};
      }
    }
    final map = <String, String>{};
    if (raw is List) {
      for (final row in raw.whereType<Map<String, dynamic>>()) {
        final label = row['label']?.toString().trim() ?? '';
        final value = row['value']?.toString().trim() ?? '';
        if (label.isNotEmpty && value.isNotEmpty) map[label] = value;
      }
      return map;
    }
    if (raw is! Map) return const {};
    for (final entry in raw.entries) {
      final key = entry.key.toString().trim();
      final value = entry.value?.toString().trim() ?? '';
      if (key.isNotEmpty && value.isNotEmpty) {
        map[key] = value;
      }
    }
    return map;
  }

  static List<MallProductVariantOptionModel> _parseVariants(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(MallProductVariantOptionModel.fromJson)
        .toList();
  }

  static Map<int, int> _parseWarehouseStocks(Object? raw) {
    if (raw is! List) return const {};
    final stocks = <int, int>{};
    for (final item in raw.whereType<Map<String, dynamic>>()) {
      final wId = (item['warehouse_id'] as num?)?.toInt();
      final qty = (item['stock'] as num?)?.toInt() ??
          (item['available_stock'] as num?)?.toInt() ??
          0;
      if (wId != null && wId > 0) {
        stocks[wId] = qty;
      }
    }
    return stocks;
  }
}

class MallHighlightModel extends MallHighlightEntity {
  const MallHighlightModel({
    required super.badgeLabel,
    required super.title,
    required super.product,
  });

  static MallHighlightModel? fromJson(Map<String, dynamic> json) {
    final variant = json['variant'];
    if (variant is! Map<String, dynamic>) return null;
    final product = MallProductModel.fromJson(variant);
    return MallHighlightModel(
      badgeLabel: _nonEmpty(json['badge_label']) ?? 'PILIHAN KAMI',
      title: _nonEmpty(json['custom_title']) ?? product.name,
      product: product,
    );
  }
}

/// `CartResponse` (`usecase/cart/dto.go`): one line per ordered variant, or a
/// package with its selections in `items`.
class MallCartItemModel extends CartItemEntity {
  const MallCartItemModel({
    required super.id,
    required super.product,
    super.variant,
    super.quantity,
    super.isSelected,
    super.packageId,
    super.packageItems,
  });

  factory MallCartItemModel.fromJson(Map<String, dynamic> json) {
    final prices = _parsePrices(json);
    final current = _toInt(json['price']);
    final sell = current > 0 ? current : prices.sell;
    final variantId = _toInt(json['variant_id']);
    final parentId = _toInt(json['parent_id']);
    final packageId = _toInt(json['package_id']);
    final stock = _toInt(json['available_stock'] ?? json['stock']);
    final unavailable = json['is_out_of_stock'] == true ||
        json['is_active'] == false ||
        json['is_active_price'] == false;
    final image = mallAssetUrl(json['image_url']);
    final name = _nonEmpty(json['item_name']) ?? _nonEmpty(json['variant_name']) ?? 'Produk Nine';
    final hasParent = parentId > 0 && parentId != variantId;
    final attributes = json['attributes'];
    final items = json['items'];

    return MallCartItemModel(
      id: _toInt(json['id']),
      product: MallProductEntity(
        id: packageId > 0 ? packageId : (hasParent ? parentId : variantId),
        categoryId: 0,
        productName: name,
        name: name,
        subtitle: '',
        sku: json['sku']?.toString() ?? '',
        price: prices.original,
        discPrice: sell,
        imageUrl: _nonEmpty(image),
        slug: json['item_slug']?.toString() ?? '',
        stock: unavailable ? 0 : stock,
      ),
      variant: packageId == 0 && hasParent
          ? MallProductVariantOptionEntity(
              id: variantId,
              name: _nonEmpty(json['variant_name']) ?? name,
              sku: json['sku']?.toString() ?? '',
              price: prices.original,
              discPrice: sell,
              stock: unavailable ? 0 : stock,
              imageUrl: image,
              attributeLabel: attributes is Map ? attributes.values.join(' • ') : '',
            )
          : null,
      quantity: _toInt(json['qty']) > 0 ? _toInt(json['qty']) : 1,
      isSelected: json['is_checked'] != false,
      packageId: packageId > 0 ? packageId : null,
      packageItems: packageId > 0 && items is List
          ? [
              for (final i in items.whereType<Map<String, dynamic>>())
                MallCartPackageItem(
                  variantId: _toInt(i['variant_id']),
                  childVariantId: _toInt(i['selected_child_id']) > 0
                      ? _toInt(i['selected_child_id'])
                      : null,
                  name: i['name']?.toString() ?? '',
                  quantity: _toInt(i['qty']) > 0 ? _toInt(i['qty']) : 1,
                ),
            ]
          : const [],
    );
  }
}

int _toInt(Object? v) =>
    v is num ? v.round() : (num.tryParse(v?.toString() ?? '')?.round() ?? 0);

String? _nonEmpty(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

class MallPaymentMethodModel extends MallPaymentMethodEntity {
  const MallPaymentMethodModel({
    required super.slug,
    required super.name,
    required super.category,
    super.description,
  });

  factory MallPaymentMethodModel.fromJson(Map<String, dynamic> json) => MallPaymentMethodModel(
        slug: json['slug']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        category: json['category']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
      );
}

class MallShippingOptionModel extends MallShippingOptionEntity {
  const MallShippingOptionModel({
    required super.courierCode,
    required super.courierName,
    required super.serviceType,
    required super.cost,
    super.etd,
    super.isAvailable,
  });

  /// Accepts both `CourierServiceOption` (`price`) and `PreviewShippingResponse` (`cost`).
  factory MallShippingOptionModel.fromJson(Map<String, dynamic> json) => MallShippingOptionModel(
        courierCode: json['courier_code']?.toString() ?? '',
        courierName: json['courier_name']?.toString() ?? json['courier_code']?.toString() ?? '',
        serviceType: json['service_type']?.toString() ?? '',
        cost: _toInt(json['price'] ?? json['cost']),
        etd: json['etd']?.toString() ?? '',
        isAvailable: json['is_available'] != false &&
            json['status']?.toString().toUpperCase() != 'UNAVAILABLE',
      );
}

/// `PreviewOrderResponse` (`usecase/order/dto.go`).
class MallOrderPreviewModel extends MallOrderPreviewEntity {
  const MallOrderPreviewModel({
    required super.subtotal,
    super.productDiscount,
    super.shippingCost,
    super.shippingDiscount,
    super.koinDiscount,
    super.adminFee,
    super.packagingFee,
    required super.grandTotal,
    super.maxKoinAllowed,
    super.selectedShipping,
    super.shippingOptions,
    super.stockIssues,
    super.productVoucherIssue,
    super.shippingVoucherIssue,
  });

  factory MallOrderPreviewModel.fromJson(Map<String, dynamic> json) {
    final shipping = json['shipping'];
    final shippingMap = shipping is Map<String, dynamic> ? shipping : const <String, dynamic>{};
    final options = shippingMap['available_services'];
    final selected = MallShippingOptionModel.fromJson(shippingMap);
    final issues = json['stock_issues'];
    return MallOrderPreviewModel(
      subtotal: _toInt(json['subtotal']),
      productDiscount: _toInt(json['product_discount']),
      shippingCost: _toInt(json['net_shipping_cost'] ?? json['shipping_cost']),
      shippingDiscount: _toInt(json['shipping_discount']),
      koinDiscount: _toInt(json['koin_discount']),
      adminFee: _toInt(json['admin_fee']),
      packagingFee: _toInt(json['packaging_fee']),
      grandTotal: _toInt(json['grand_total']),
      maxKoinAllowed: _toInt(json['max_koin_allowed']),
      selectedShipping:
          selected.courierCode.isNotEmpty && selected.isAvailable ? selected : null,
      shippingOptions: options is List
          ? options
              .whereType<Map<String, dynamic>>()
              .map(MallShippingOptionModel.fromJson)
              .where((o) => o.isAvailable && o.courierCode.isNotEmpty)
              .toList()
          : const [],
      stockIssues: issues is List
          ? issues
              .whereType<Map<String, dynamic>>()
              .map(
                (i) => '${i['variant_name'] ?? 'Produk'}: stok tersedia ${_toInt(i['available'])} '
                    'dari ${_toInt(i['requested'])} yang diminta',
              )
              .toList()
          : const [],
      productVoucherIssue: _voucherIssue(json['vouchers'], 'product'),
      shippingVoucherIssue: _voucherIssue(json['vouchers'], 'shipping'),
    );
  }

  static String? _voucherIssue(dynamic vouchers, String kind) {
    final detail = vouchers is Map ? vouchers[kind] : null;
    if (detail is! Map || detail['is_valid'] != false) return null;
    return _nonEmpty(detail['message']) ?? 'Voucher tidak dapat digunakan.';
  }
}

/// `PaymentCoreResponse` (`usecase/payment/dto.go`).
class MallPaymentSessionModel extends MallPaymentSessionEntity {
  const MallPaymentSessionModel({
    required super.orderNumber,
    required super.amount,
    required super.paymentType,
    super.qrImageUrl,
    super.vaNumber,
    super.vaBank,
    super.paymentCode,
    super.paymentPage,
    super.expiresAt,
    super.status,
  });

  factory MallPaymentSessionModel.fromJson(Map<String, dynamic> json) {
    final vaList = json['vaNumbers'];
    final firstVa = vaList is List && vaList.isNotEmpty && vaList.first is Map
        ? vaList.first as Map
        : const {};
    final rawExpiry = _nonEmpty(json['expiredAt']);
    return MallPaymentSessionModel(
      orderNumber: json['orderNumber']?.toString() ?? '',
      amount: _toInt(json['grossAmount']),
      paymentType: json['paymentType']?.toString() ?? '',
      qrImageUrl: _nonEmpty(json['qrCodeUrl']),
      vaNumber: _nonEmpty(firstVa['vaNumber']) ??
          _nonEmpty(json['permataVaNumber']) ??
          _nonEmpty(json['billKey']),
      vaBank: _nonEmpty(firstVa['bank']) ?? _nonEmpty(json['billerCode']),
      paymentCode: _nonEmpty(json['paymentCode']),
      paymentPage: _midtransPage(json['redirectUrl'] ?? json['snapRedirectUrl']),
      expiresAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
      status: MallPaymentStatus.fromApi(
        (json['status'] ?? json['transactionStatus'] ?? '').toString(),
      ),
    );
  }

  /// Customers pay there, so only Midtrans' own secure pages are accepted.
  static Uri? _midtransPage(dynamic raw) {
    final uri = Uri.tryParse(raw?.toString() ?? '');
    if (uri == null || uri.scheme != 'https') return null;
    return uri.host.endsWith('.midtrans.com') ? uri : null;
  }
}

class MallShipmentTrackingModel extends MallShipmentTrackingEntity {
  const MallShipmentTrackingModel({
    required super.awbNumber,
    required super.courier,
    required super.status,
    required super.lastLocation,
    super.updatedAt,
  });

  /// `TrackingResponse` (`usecase/shipment/dto.go`): the newest event comes last.
  factory MallShipmentTrackingModel.fromJson(Map<String, dynamic> json) {
    final detail = json['detail'];
    final history = json['history'];
    final events = history is List
        ? history.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final last = events.isEmpty ? const <String, dynamic>{} : events.last;
    return MallShipmentTrackingModel(
      awbNumber: json['awb']?.toString() ?? '',
      courier: _nonEmpty(detail is Map ? detail['courier_name'] : null) ?? 'J&T Express',
      status: _nonEmpty(last['status']) ?? 'Menunggu diproses kurir',
      lastLocation: [
        ?_nonEmpty(last['storeName']) ?? _nonEmpty(last['city_name']),
        ?_nonEmpty(last['note']),
      ].join(' • '),
      updatedAt: DateTime.tryParse(last['date_time']?.toString() ?? ''),
    );
  }
}
