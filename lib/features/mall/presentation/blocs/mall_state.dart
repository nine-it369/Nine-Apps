import 'package:equatable/equatable.dart';
import '../../domain/entities/mall_entities.dart';

enum MallStatus { initial, loading, loaded, error }

class MallState extends Equatable {
  final MallStatus status;
  final List<MallCarouselEntity> carousels;
  final List<MallCategoryEntity> categories;
  final List<MallWarehouseEntity> warehouses;
  final MallWarehouseEntity? selectedWarehouse;
  final List<MallProductEntity> products;
  final List<MallProductEntity> flashSaleProducts;
  final List<MallVideoEntity> videos;
  final List<MallVoucherEntity> vouchers;
  final List<CartItemEntity> cartItems;
  final int? selectedCategoryId;
  final String searchQuery;
  final MallSortOption sortOption;
  final bool isTrackingShipment;
  final MallShipmentTrackingEntity? shipmentTracking;
  final String? trackingError;
  final String? errorMessage;
  final String? successMessage;

  const MallState({
    this.status = MallStatus.initial,
    this.carousels = const [],
    this.categories = const [],
    this.warehouses = const [],
    this.selectedWarehouse,
    this.products = const [],
    this.flashSaleProducts = const [],
    this.videos = const [],
    this.vouchers = const [],
    this.cartItems = const [],
    this.selectedCategoryId,
    this.searchQuery = '',
    this.sortOption = MallSortOption.all,
    this.isTrackingShipment = false,
    this.shipmentTracking,
    this.trackingError,
    this.errorMessage,
    this.successMessage,
  });

  /// O(n) filtered product list for landing search & category chips.
  List<MallProductEntity> get filteredProducts {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    return products.where((p) {
      final matchesCategory =
          selectedCategoryId == null || p.categoryId == selectedCategoryId;
      if (!matchesCategory) return false;
      if (normalizedQuery.isEmpty) return true;
      return p.name.toLowerCase().contains(normalizedQuery) ||
          p.productName.toLowerCase().contains(normalizedQuery) ||
          p.sku.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  /// O(n log n) sorted product list for `MallCategoryScreen`.
  List<MallProductEntity> sortedProductsForCategory({
    int? categoryId,
    MallSortOption? sort,
  }) {
    final activeSort = sort ?? sortOption;
    final warehouseId = selectedWarehouse?.id;
    final base = products.where((p) {
      if (categoryId != null && categoryId > 0 && p.categoryId != categoryId) {
        return false;
      }
      if (activeSort == MallSortOption.inStock) {
        return p.stockForWarehouse(warehouseId) > 0;
      }
      return true;
    }).toList();

    switch (activeSort) {
      case MallSortOption.all:
        return base;
      case MallSortOption.inStock:
        base.sort(
          (a, b) => b
              .stockForWarehouse(warehouseId)
              .compareTo(a.stockForWarehouse(warehouseId)),
        );
        return base;
      case MallSortOption.lowestPrice:
        base.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
        return base;
      case MallSortOption.highestPrice:
        base.sort((a, b) => b.effectivePrice.compareTo(a.effectivePrice));
        return base;
    }
  }

  int get cartTotalQuantity => cartItems.fold(0, (sum, i) => sum + i.quantity);

  List<CartItemEntity> get selectedCartItems =>
      cartItems.where((i) => i.isSelected).toList();

  int get cartSelectedSubtotal =>
      selectedCartItems.fold(0, (sum, i) => sum + i.subtotal);

  int get cartSelectedCount =>
      selectedCartItems.fold(0, (sum, i) => sum + i.quantity);

  int get activeWarehouseReadyProductCount {
    final warehouseId = selectedWarehouse?.id;
    return products.where((p) => p.stockForWarehouse(warehouseId) > 0).length;
  }

  MallState copyWith({
    MallStatus? status,
    List<MallCarouselEntity>? carousels,
    List<MallCategoryEntity>? categories,
    List<MallWarehouseEntity>? warehouses,
    MallWarehouseEntity? selectedWarehouse,
    List<MallProductEntity>? products,
    List<MallProductEntity>? flashSaleProducts,
    List<MallVideoEntity>? videos,
    List<MallVoucherEntity>? vouchers,
    List<CartItemEntity>? cartItems,
    int? selectedCategoryId,
    bool clearCategory = false,
    String? searchQuery,
    MallSortOption? sortOption,
    bool? isTrackingShipment,
    MallShipmentTrackingEntity? shipmentTracking,
    bool clearTracking = false,
    String? trackingError,
    String? errorMessage,
    String? successMessage,
  }) {
    return MallState(
      status: status ?? this.status,
      carousels: carousels ?? this.carousels,
      categories: categories ?? this.categories,
      warehouses: warehouses ?? this.warehouses,
      selectedWarehouse: selectedWarehouse ?? this.selectedWarehouse,
      products: products ?? this.products,
      flashSaleProducts: flashSaleProducts ?? this.flashSaleProducts,
      videos: videos ?? this.videos,
      vouchers: vouchers ?? this.vouchers,
      cartItems: cartItems ?? this.cartItems,
      selectedCategoryId:
          clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
      isTrackingShipment: isTrackingShipment ?? this.isTrackingShipment,
      shipmentTracking:
          clearTracking ? null : (shipmentTracking ?? this.shipmentTracking),
      trackingError: trackingError,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        carousels,
        categories,
        warehouses,
        selectedWarehouse,
        products,
        flashSaleProducts,
        videos,
        vouchers,
        cartItems,
        selectedCategoryId,
        searchQuery,
        sortOption,
        isTrackingShipment,
        shipmentTracking,
        trackingError,
        errorMessage,
        successMessage,
      ];
}
