import '../../domain/entities/mall_entities.dart';

class MallCarouselModel extends MallCarouselEntity {
  const MallCarouselModel({
    required super.batchName,
    required super.imageUrl,
  });

  factory MallCarouselModel.fromJson(Map<String, dynamic> json) {
    final urls = json['urls'];
    var resolvedUrl = '';
    if (urls is String) {
      resolvedUrl = urls;
    } else if (urls is List && urls.isNotEmpty) {
      resolvedUrl = urls.first.toString();
    } else if (json['image_url'] is String) {
      resolvedUrl = json['image_url'] as String;
    }

    return MallCarouselModel(
      batchName: json['batch_name'] as String? ?? 'banner',
      imageUrl: resolvedUrl,
    );
  }
}

class MallCategoryModel extends MallCategoryEntity {
  const MallCategoryModel({
    required super.id,
    super.parentId,
    required super.name,
    required super.slug,
  });

  factory MallCategoryModel.fromJson(Map<String, dynamic> json) {
    return MallCategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      parentId: (json['parent_id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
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
  });

  factory MallProductVariantOptionModel.fromJson(Map<String, dynamic> json) {
    final price = (json['price'] as num?)?.toInt() ?? 0;
    final discPrice = (json['disc_price'] as num?)?.toInt() ?? price;
    return MallProductVariantOptionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      price: price,
      discPrice: discPrice > 0 ? discPrice : price,
      stock: (json['stock'] as num?)?.toInt() ??
          (json['available_stock'] as num?)?.toInt() ??
          0,
    );
  }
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
      description: json['description'] as String? ?? '',
      posterUrl: json['poster_url'] as String? ??
          json['thumbnail_url'] as String? ??
          '',
      videoUrl: json['video_url'] as String? ?? json['url'] as String? ?? '',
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
  });

  factory MallVoucherModel.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String? ?? '';
    final type = (json['discount_type'] as String? ?? 'fixed').toLowerCase();
    final value = (json['discount_value'] as num?)?.toInt() ?? 0;
    final isShipping = type.contains('ship') ||
        (json['voucher_type'] as String? ?? '').toLowerCase().contains('ship');

    final discountLabel = isShipping
        ? 'FREE'
        : type == 'percentage'
            ? '$value%'
            : value >= 1000
                ? '${(value / 1000).round()}Rb'
                : 'Rp$value';
    final discountUnit = isShipping ? 'ONGKIR' : 'OFF';

    return MallVoucherModel(
      code: code,
      title: json['name'] as String? ?? json['title'] as String? ?? code,
      subtitle: json['description'] as String? ?? '',
      badgeLabel: isShipping ? 'ONGKIR' : 'MALL',
      discountLabel: discountLabel,
      discountUnit: discountUnit,
      minPurchase: (json['min_purchase'] as num?)?.toInt() ?? 0,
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
  });

  factory MallProductModel.fromJson(Map<String, dynamic> json) {
    final price = (json['price'] as num?)?.toInt() ?? 0;
    final rawDisc = (json['disc_price'] as num?)?.toInt() ??
        (json['promo_price'] as num?)?.toInt() ??
        price;
    final discPrice = rawDisc > 0 ? rawDisc : price;

    return MallProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      productName: json['product_name'] as String? ?? 'Nine Autoseries',
      name: json['name'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      price: price,
      discPrice: discPrice,
      installationPrice: (json['installation_price'] as num?)?.toInt() ?? 0,
      installationPricePromo:
          (json['installation_price_promo'] as num?)?.toInt() ?? 0,
      thumbnailId: json['thumbnail_id'] as String?,
      imageUrl: json['image_url'] as String?,
      isFlashSale: json['is_flash_sale'] as bool? ??
          (discPrice > 0 && discPrice < price),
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
          if (e is String) return e;
          if (e is Map<String, dynamic>) {
            return e['url'] as String? ?? e['image_url'] as String? ?? '';
          }
          return '';
        })
        .where((url) => url.isNotEmpty)
        .toList();
  }

  static Map<String, String> _parseSpecs(Object? raw) {
    if (raw is! Map) return const {};
    final map = <String, String>{};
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
    );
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
      expiresAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
      status: MallPaymentStatus.fromApi(
        (json['status'] ?? json['transactionStatus'] ?? '').toString(),
      ),
    );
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

  factory MallShipmentTrackingModel.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['updated_at'] ?? json['last_update'])?.toString();
    return MallShipmentTrackingModel(
      awbNumber: (json['awb_number'] ?? json['awb'] ?? '').toString(),
      courier: (json['courier'] ?? json['expedition'] ?? 'Ekspedisi Nine')
          .toString(),
      status: (json['status'] ?? json['current_status'] ?? 'Dalam Proses')
          .toString(),
      lastLocation: (json['last_location'] ??
              json['description'] ??
              'Menunggu pembaruan kurir')
          .toString(),
      updatedAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
    );
  }
}
