import 'package:equatable/equatable.dart';
import '../../domain/entities/mall_entities.dart';

enum MallStatus { initial, loading, loaded, error }

class MallState extends Equatable {
  final MallStatus status;
  final List<MallCarouselEntity> carousels;
  final List<MallCategoryEntity> categories;
  final List<MallWarehouseEntity> warehouses;
  final MallWarehouseEntity? selectedWarehouse;

  /// First page of the full catalog; the landing continues from here.
  final MallCatalogPage catalog;
  final List<MallProductEntity> newArrivals;
  final List<MallProductEntity> popularProducts;
  final List<MallHighlightEntity> highlights;
  final List<MallProductEntity> flashSaleProducts;
  final List<MallVideoEntity> videos;
  final List<MallVoucherEntity> vouchers;
  final List<CartItemEntity> cartItems;
  final bool isSignedIn;

  /// N-Coins wish from the cart; the amount is decided by the backend at checkout.
  final bool useKoin;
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
    this.catalog = const MallCatalogPage(),
    this.newArrivals = const [],
    this.popularProducts = const [],
    this.highlights = const [],
    this.flashSaleProducts = const [],
    this.videos = const [],
    this.vouchers = const [],
    this.cartItems = const [],
    this.isSignedIn = false,
    this.useKoin = false,
    this.isTrackingShipment = false,
    this.shipmentTracking,
    this.trackingError,
    this.errorMessage,
    this.successMessage,
  });

  List<MallProductEntity> get products => catalog.items;

  int get cartTotalQuantity => cartItems.fold(0, (sum, i) => sum + i.quantity);

  List<CartItemEntity> get selectedCartItems =>
      cartItems.where((i) => i.isSelected).toList();

  int get cartSelectedSubtotal =>
      selectedCartItems.fold(0, (sum, i) => sum + i.subtotal);

  int get cartSelectedCount =>
      selectedCartItems.fold(0, (sum, i) => sum + i.quantity);

  bool get isInitialLoading =>
      products.isEmpty && (status == MallStatus.initial || status == MallStatus.loading);

  MallState copyWith({
    MallStatus? status,
    List<MallCarouselEntity>? carousels,
    List<MallCategoryEntity>? categories,
    List<MallWarehouseEntity>? warehouses,
    MallWarehouseEntity? selectedWarehouse,
    MallCatalogPage? catalog,
    List<MallProductEntity>? newArrivals,
    List<MallProductEntity>? popularProducts,
    List<MallHighlightEntity>? highlights,
    List<MallProductEntity>? flashSaleProducts,
    List<MallVideoEntity>? videos,
    List<MallVoucherEntity>? vouchers,
    List<CartItemEntity>? cartItems,
    bool? isSignedIn,
    bool? useKoin,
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
      catalog: catalog ?? this.catalog,
      newArrivals: newArrivals ?? this.newArrivals,
      popularProducts: popularProducts ?? this.popularProducts,
      highlights: highlights ?? this.highlights,
      flashSaleProducts: flashSaleProducts ?? this.flashSaleProducts,
      videos: videos ?? this.videos,
      vouchers: vouchers ?? this.vouchers,
      cartItems: cartItems ?? this.cartItems,
      isSignedIn: isSignedIn ?? this.isSignedIn,
      useKoin: useKoin ?? this.useKoin,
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
        catalog,
        newArrivals,
        popularProducts,
        highlights,
        flashSaleProducts,
        videos,
        vouchers,
        cartItems,
        isSignedIn,
        useKoin,
        isTrackingShipment,
        shipmentTracking,
        trackingError,
        errorMessage,
        successMessage,
      ];
}
