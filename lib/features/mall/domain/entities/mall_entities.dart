import 'package:equatable/equatable.dart';

/// Sort options for Mall product catalog & category grids.
enum MallSortOption {
  all,
  inStock,
  lowestPrice,
  highestPrice,
}

/// Payment method offered by the backend (`GET /payment-methods`).
/// The `slug` is sent as `paymentMethod` to `POST /payments/create`.
class MallPaymentMethodEntity extends Equatable {
  final String slug;
  final String name;
  final String category;
  final String description;

  const MallPaymentMethodEntity({
    required this.slug,
    required this.name,
    required this.category,
    this.description = '',
  });

  bool get isQris => category == 'qris' || slug == 'qris';

  @override
  List<Object?> get props => [slug, name, category, description];
}

/// Courier service returned by `POST /orders/preview` (`shipping.available_services`).
class MallShippingOptionEntity extends Equatable {
  final String courierCode;
  final String courierName;
  final String serviceType;
  final int cost;
  final String etd;
  final bool isAvailable;

  const MallShippingOptionEntity({
    required this.courierCode,
    required this.courierName,
    required this.serviceType,
    required this.cost,
    this.etd = '',
    this.isAvailable = true,
  });

  bool sameService(MallShippingOptionEntity? other) =>
      other != null && other.courierCode == courierCode && other.serviceType == serviceType;

  @override
  List<Object?> get props => [courierCode, courierName, serviceType, cost, etd, isAvailable];
}

/// Server-side price breakdown from `POST /orders/preview`. The app never
/// computes shipping, coin discount or totals itself (Agents.md §3.1).
class MallOrderPreviewEntity extends Equatable {
  final int subtotal;
  final int productDiscount;
  final int shippingCost;
  final int shippingDiscount;
  final int koinDiscount;
  final int adminFee;
  final int packagingFee;
  final int grandTotal;
  final int maxKoinAllowed;
  final MallShippingOptionEntity? selectedShipping;
  final List<MallShippingOptionEntity> shippingOptions;
  final List<String> stockIssues;

  const MallOrderPreviewEntity({
    required this.subtotal,
    this.productDiscount = 0,
    this.shippingCost = 0,
    this.shippingDiscount = 0,
    this.koinDiscount = 0,
    this.adminFee = 0,
    this.packagingFee = 0,
    required this.grandTotal,
    this.maxKoinAllowed = 0,
    this.selectedShipping,
    this.shippingOptions = const [],
    this.stockIssues = const [],
  });

  bool get canCheckout => stockIssues.isEmpty && selectedShipping != null;

  @override
  List<Object?> get props => [
        subtotal,
        productDiscount,
        shippingCost,
        shippingDiscount,
        koinDiscount,
        adminFee,
        packagingFee,
        grandTotal,
        maxKoinAllowed,
        selectedShipping,
        shippingOptions,
        stockIssues,
      ];
}

/// Payment status, normalized from Midtrans (`payment_query.go`
/// `normalizeMidtransStatus`) and the order status sent as the first SSE event.
enum MallPaymentStatus {
  waiting,
  paid,
  expired,
  failed;

  static MallPaymentStatus fromApi(String raw) => switch (raw.trim().toLowerCase()) {
        'paid' ||
        'success' ||
        'settlement' ||
        'capture' ||
        'confirmed' ||
        'shipped' ||
        'delivered' ||
        'completed' =>
          MallPaymentStatus.paid,
        'expired' || 'expire' => MallPaymentStatus.expired,
        'failed' ||
        'deny' ||
        'denied' ||
        'cancel' ||
        'canceled' ||
        'cancelled' ||
        'rejected' ||
        'refunded' =>
          MallPaymentStatus.failed,
        _ => MallPaymentStatus.waiting,
      };
}

/// Normalized Mall order lifecycle status for Order History filters & badges.
enum MallOrderStatus {
  awaitingPayment,
  shipping,
  completed,
  cancelled;

  static MallOrderStatus fromApi(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'pending':
      case 'awaiting_payment':
      case 'unpaid':
        return MallOrderStatus.awaitingPayment;
      case 'paid':
      case 'confirmed':
      case 'processing':
      case 'shipped':
      case 'on_delivery':
      case 'dikirim':
        return MallOrderStatus.shipping;
      case 'delivered':
      case 'completed':
      case 'selesai':
        return MallOrderStatus.completed;
      case 'cancelled':
      case 'canceled':
      case 'expired':
      case 'refunded':
      case 'failed':
      default:
        return MallOrderStatus.cancelled;
    }
  }
}

class MallCarouselEntity extends Equatable {
  final String batchName;
  final String imageUrl;

  const MallCarouselEntity({
    required this.batchName,
    required this.imageUrl,
  });

  @override
  List<Object?> get props => [batchName, imageUrl];
}

class MallCategoryEntity extends Equatable {
  final int id;
  final int? parentId;
  final String name;
  final String slug;

  const MallCategoryEntity({
    required this.id,
    this.parentId,
    required this.name,
    required this.slug,
  });

  @override
  List<Object?> get props => [id, parentId, name, slug];
}

class MallWarehouseEntity extends Equatable {
  final int id;
  final String name;
  final String city;
  final String? distanceText;
  final bool isActive;

  const MallWarehouseEntity({
    required this.id,
    required this.name,
    this.city = '',
    this.distanceText,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, city, distanceText, isActive];
}

class MallProductVariantOptionEntity extends Equatable {
  final int id;
  final String name;
  final String sku;
  final int price;
  final int discPrice;
  final int stock;

  const MallProductVariantOptionEntity({
    required this.id,
    required this.name,
    this.sku = '',
    required this.price,
    required this.discPrice,
    this.stock = 0,
  });

  int get effectivePrice => discPrice > 0 ? discPrice : price;

  @override
  List<Object?> get props => [id, name, sku, price, discPrice, stock];
}

class MallProductReviewEntity extends Equatable {
  final int id;
  final String authorName;
  final String? vehicleModel;
  final double rating;
  final String comment;
  final DateTime? createdAt;

  const MallProductReviewEntity({
    required this.id,
    required this.authorName,
    this.vehicleModel,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        authorName,
        vehicleModel,
        rating,
        comment,
        createdAt,
      ];
}

class MallVideoEntity extends Equatable {
  final int id;
  final String title;
  final String description;
  final String posterUrl;
  final String videoUrl;

  const MallVideoEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.posterUrl,
    this.videoUrl = '',
  });

  @override
  List<Object?> get props => [id, title, description, posterUrl, videoUrl];
}

class MallVoucherEntity extends Equatable {
  final String code;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final String discountLabel;
  final String discountUnit;
  final int minPurchase;

  const MallVoucherEntity({
    required this.code,
    required this.title,
    required this.subtitle,
    this.badgeLabel = 'MALL',
    required this.discountLabel,
    required this.discountUnit,
    this.minPurchase = 0,
  });

  @override
  List<Object?> get props => [
        code,
        title,
        subtitle,
        badgeLabel,
        discountLabel,
        discountUnit,
        minPurchase,
      ];
}

class MallProductEntity extends Equatable {
  final int id;
  final int categoryId;
  final String productName;
  final String name;
  final String subtitle;
  final String sku;
  final int price;
  final int discPrice;
  final int installationPrice;
  final int installationPricePromo;
  final String? thumbnailId;
  final String? imageUrl;
  final bool isFlashSale;
  final String slug;
  final String description;
  final int stock;
  final List<String> galleryUrls;
  final Map<String, String> specs;
  final List<MallProductVariantOptionEntity> variants;
  final Map<int, int> warehouseStocks;
  final double rating;
  final int reviewCount;

  const MallProductEntity({
    required this.id,
    required this.categoryId,
    required this.productName,
    required this.name,
    required this.subtitle,
    required this.sku,
    required this.price,
    required this.discPrice,
    this.installationPrice = 0,
    this.installationPricePromo = 0,
    this.thumbnailId,
    this.imageUrl,
    this.isFlashSale = false,
    this.slug = '',
    this.description = '',
    this.stock = 0,
    this.galleryUrls = const [],
    this.specs = const {},
    this.variants = const [],
    this.warehouseStocks = const {},
    this.rating = 0,
    this.reviewCount = 0,
  });

  int get effectivePrice => discPrice > 0 ? discPrice : price;

  bool get hasDiscount => price > effectivePrice && price > 0;

  int get discountPercent =>
      hasDiscount ? (((price - effectivePrice) / price) * 100).round() : 0;

  int stockForWarehouse(int? warehouseId) {
    if (warehouseId != null && warehouseStocks.containsKey(warehouseId)) {
      return warehouseStocks[warehouseId]!;
    }
    return stock;
  }

  String get resolvedImageUrl {
    if (imageUrl != null && imageUrl!.startsWith('http')) return imageUrl!;
    if (thumbnailId != null && thumbnailId!.isNotEmpty) {
      return 'https://directus.nine.co.id/assets/$thumbnailId?format=webp&quality=80';
    }
    return '';
  }

  List<String> get resolvedGalleryUrls {
    if (galleryUrls.isNotEmpty) return galleryUrls;
    final primary = resolvedImageUrl;
    return primary.isNotEmpty ? [primary] : const [];
  }

  @override
  List<Object?> get props => [
        id,
        categoryId,
        productName,
        name,
        subtitle,
        sku,
        price,
        discPrice,
        installationPrice,
        installationPricePromo,
        thumbnailId,
        imageUrl,
        isFlashSale,
        slug,
        description,
        stock,
        galleryUrls,
        specs,
        variants,
        warehouseStocks,
        rating,
        reviewCount,
      ];
}

class CartItemEntity extends Equatable {
  final int id;
  final MallProductEntity product;
  final int quantity;
  final String warehouseName;
  final String? selectedVariantName;
  final bool isSelected;
  final bool withInstallation;

  const CartItemEntity({
    required this.id,
    required this.product,
    this.quantity = 1,
    this.warehouseName = 'Gudang Utama',
    this.selectedVariantName,
    this.isSelected = true,
    this.withInstallation = false,
  });

  int get unitPrice => product.effectivePrice;

  int get subtotal =>
      unitPrice * quantity + (withInstallation ? product.installationPrice : 0);

  CartItemEntity copyWith({
    int? quantity,
    bool? isSelected,
    bool? withInstallation,
    String? warehouseName,
    String? selectedVariantName,
  }) {
    return CartItemEntity(
      id: id,
      product: product,
      quantity: quantity ?? this.quantity,
      warehouseName: warehouseName ?? this.warehouseName,
      selectedVariantName: selectedVariantName ?? this.selectedVariantName,
      isSelected: isSelected ?? this.isSelected,
      withInstallation: withInstallation ?? this.withInstallation,
    );
  }

  @override
  List<Object?> get props => [
        id,
        product,
        quantity,
        warehouseName,
        selectedVariantName,
        isSelected,
        withInstallation,
      ];
}

/// Input for both `POST /orders/preview` and `POST /orders`. Contains only
/// what the backend needs (Agents.md §3.7) — no client-computed prices.
class MallCheckoutRequest extends Equatable {
  final List<CartItemEntity> items;
  final int addressId;
  final int? warehouseId;
  final MallShippingOptionEntity? shipping;
  final String? paymentMethodSlug;
  final bool useKoin;
  final int koinUsed;

  const MallCheckoutRequest({
    required this.items,
    required this.addressId,
    this.warehouseId,
    this.shipping,
    this.paymentMethodSlug,
    this.useKoin = false,
    this.koinUsed = 0,
  });

  @override
  List<Object?> get props =>
      [items, addressId, warehouseId, shipping, paymentMethodSlug, useKoin, koinUsed];
}

/// Real payment instructions from `POST /payments/create` or
/// `GET /payments/:orderNumber`. Nothing here is ever fabricated client-side.
class MallPaymentSessionEntity extends Equatable {
  final String orderNumber;
  final int amount;
  final String paymentType;
  final String? qrImageUrl;
  final String? vaNumber;
  final String? vaBank;
  final String? paymentCode;
  final DateTime? expiresAt;
  final MallPaymentStatus status;

  const MallPaymentSessionEntity({
    required this.orderNumber,
    required this.amount,
    required this.paymentType,
    this.qrImageUrl,
    this.vaNumber,
    this.vaBank,
    this.paymentCode,
    this.expiresAt,
    this.status = MallPaymentStatus.waiting,
  });

  /// The customer has something real to pay with.
  bool get hasInstructions =>
      (qrImageUrl?.isNotEmpty ?? false) ||
      (vaNumber?.isNotEmpty ?? false) ||
      (paymentCode?.isNotEmpty ?? false);

  Duration remainingAt(DateTime now) {
    final end = expiresAt;
    if (end == null) return Duration.zero;
    final diff = end.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  MallPaymentSessionEntity copyWith({MallPaymentStatus? status}) => MallPaymentSessionEntity(
        orderNumber: orderNumber,
        amount: amount,
        paymentType: paymentType,
        qrImageUrl: qrImageUrl,
        vaNumber: vaNumber,
        vaBank: vaBank,
        paymentCode: paymentCode,
        expiresAt: expiresAt,
        status: status ?? this.status,
      );

  @override
  List<Object?> get props => [
        orderNumber,
        amount,
        paymentType,
        qrImageUrl,
        vaNumber,
        vaBank,
        paymentCode,
        expiresAt,
        status,
      ];
}

class MallShipmentTrackingEntity extends Equatable {
  final String awbNumber;
  final String courier;
  final String status;
  final String lastLocation;
  final DateTime? updatedAt;

  const MallShipmentTrackingEntity({
    required this.awbNumber,
    required this.courier,
    required this.status,
    required this.lastLocation,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [
        awbNumber,
        courier,
        status,
        lastLocation,
        updatedAt,
      ];
}
