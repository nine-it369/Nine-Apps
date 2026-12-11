import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';
import 'mall_event.dart';
import 'mall_state.dart';

class MallBloc extends Bloc<MallEvent, MallState> {
  final GetMallHomeDataUseCase getMallHomeDataUseCase;
  final TrackMallShipmentUseCase trackMallShipmentUseCase;

  /// Catalog, cart and shipment tracking. Checkout lives in `MallCheckoutBloc` (SRP).
  MallBloc({
    required this.getMallHomeDataUseCase,
    required this.trackMallShipmentUseCase,
  }) : super(const MallState()) {
    on<InitMallEvent>(_onInit);
    on<SelectMallWarehouseEvent>(_onSelectWarehouse);
    on<FilterMallCategoryEvent>(_onFilterCategory);
    on<SearchMallProductEvent>(_onSearchProduct);
    on<ChangeMallSortEvent>(_onChangeSort);
    on<AddToCartEvent>(_onAddToCart);
    on<UpdateCartQuantityEvent>(_onUpdateCartQuantity);
    on<ToggleCartItemSelectionEvent>(_onToggleCartItemSelection);
    on<ToggleAllCartSelectionEvent>(_onToggleAllCartSelection);
    on<RemoveCartItemEvent>(_onRemoveCartItem);
    on<RemoveSelectedCartItemsEvent>(_onRemoveSelectedCartItems);
    on<ClearCartEvent>(_onClearCart);
    on<TrackMallShipmentEvent>(_onTrackShipment);
  }

  Future<void> _onInit(
    InitMallEvent event,
    Emitter<MallState> emit,
  ) async {
    emit(state.copyWith(status: MallStatus.loading));
    final warehouseId = event.warehouseId ?? state.selectedWarehouse?.id;
    final result = await getMallHomeDataUseCase.execute(
      GetMallHomeDataParams(warehouseId: warehouseId),
    );
    result.fold(
      (failure) => emit(state.copyWith(
        status: MallStatus.error,
        errorMessage: failure.message,
      )),
      (data) {
        final activeWarehouse = state.selectedWarehouse ??
            (data.warehouses.isNotEmpty ? data.warehouses.first : null);
        emit(state.copyWith(
          status: MallStatus.loaded,
          carousels: data.carousels,
          categories: data.categories,
          warehouses: data.warehouses,
          selectedWarehouse: activeWarehouse,
          products: data.products,
          flashSaleProducts: data.flashSaleProducts,
          videos: data.videos,
          vouchers: data.vouchers,
        ));
      },
    );
  }

  Future<void> _onSelectWarehouse(
    SelectMallWarehouseEvent event,
    Emitter<MallState> emit,
  ) async {
    final updatedCart = state.cartItems
        .map((item) => item.copyWith(warehouseName: event.warehouse.name))
        .toList();
    emit(state.copyWith(
      selectedWarehouse: event.warehouse,
      cartItems: updatedCart,
      successMessage: 'Gudang pengiriman diubah ke ${event.warehouse.name}.',
    ));
    add(InitMallEvent(warehouseId: event.warehouse.id));
  }

  void _onFilterCategory(
    FilterMallCategoryEvent event,
    Emitter<MallState> emit,
  ) {
    if (event.categoryId == null || state.selectedCategoryId == event.categoryId) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategoryId: event.categoryId));
    }
  }

  void _onSearchProduct(
    SearchMallProductEvent event,
    Emitter<MallState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onChangeSort(
    ChangeMallSortEvent event,
    Emitter<MallState> emit,
  ) {
    emit(state.copyWith(sortOption: event.sortOption));
  }

  void _onAddToCart(
    AddToCartEvent event,
    Emitter<MallState> emit,
  ) {
    final existingIndex = state.cartItems.indexWhere(
      (i) =>
          i.product.id == event.product.id &&
          i.selectedVariantName == event.selectedVariantName,
    );
    final updatedItems = List<CartItemEntity>.from(state.cartItems);
    final warehouseName = state.selectedWarehouse?.name ?? 'Gudang Utama';

    if (existingIndex >= 0) {
      final existing = updatedItems[existingIndex];
      updatedItems[existingIndex] = existing.copyWith(
        quantity: existing.quantity + event.quantity,
        withInstallation: event.withInstallation,
      );
    } else {
      final newId = updatedItems.isEmpty
          ? 1
          : updatedItems.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
      updatedItems.add(
        CartItemEntity(
          id: newId,
          product: event.product,
          quantity: event.quantity,
          warehouseName: warehouseName,
          selectedVariantName: event.selectedVariantName,
          withInstallation: event.withInstallation,
        ),
      );
    }

    emit(state.copyWith(
      cartItems: updatedItems,
      successMessage: '${event.product.name} ditambahkan ke keranjang.',
    ));
  }

  void _onUpdateCartQuantity(
    UpdateCartQuantityEvent event,
    Emitter<MallState> emit,
  ) {
    final updated = state.cartItems.map((item) {
      if (item.id == event.cartItemId) {
        final newQty = item.quantity + event.delta;
        return newQty > 0 ? item.copyWith(quantity: newQty) : item;
      }
      return item;
    }).toList();

    emit(state.copyWith(cartItems: updated));
  }

  void _onToggleCartItemSelection(
    ToggleCartItemSelectionEvent event,
    Emitter<MallState> emit,
  ) {
    final updated = state.cartItems.map((item) {
      if (item.id == event.cartItemId) {
        return item.copyWith(isSelected: !item.isSelected);
      }
      return item;
    }).toList();

    emit(state.copyWith(cartItems: updated));
  }

  void _onToggleAllCartSelection(
    ToggleAllCartSelectionEvent event,
    Emitter<MallState> emit,
  ) {
    final updated = state.cartItems
        .map((item) => item.copyWith(isSelected: event.isSelected))
        .toList();

    emit(state.copyWith(cartItems: updated));
  }

  void _onRemoveCartItem(
    RemoveCartItemEvent event,
    Emitter<MallState> emit,
  ) {
    final updated =
        state.cartItems.where((i) => i.id != event.cartItemId).toList();
    emit(state.copyWith(cartItems: updated));
  }

  void _onRemoveSelectedCartItems(
    RemoveSelectedCartItemsEvent event,
    Emitter<MallState> emit,
  ) {
    final remaining = state.cartItems.where((i) => !i.isSelected).toList();
    emit(state.copyWith(
      cartItems: remaining,
      successMessage: 'Item terpilih dihapus dari keranjang.',
    ));
  }

  void _onClearCart(
    ClearCartEvent event,
    Emitter<MallState> emit,
  ) {
    emit(state.copyWith(cartItems: const []));
  }

  Future<void> _onTrackShipment(
    TrackMallShipmentEvent event,
    Emitter<MallState> emit,
  ) async {
    final trimmed = event.awbOrOrderNumber.trim();
    if (trimmed.isEmpty) {
      emit(state.copyWith(
        trackingError: 'Masukkan nomor resi pengiriman terlebih dahulu.',
      ));
      return;
    }

    emit(state.copyWith(
      isTrackingShipment: true,
      clearTracking: true,
    ));

    final result = await trackMallShipmentUseCase(trimmed);
    result.fold(
      (failure) => emit(state.copyWith(
        isTrackingShipment: false,
        trackingError: failure.message,
      )),
      (tracking) => emit(state.copyWith(
        isTrackingShipment: false,
        shipmentTracking: tracking,
      )),
    );
  }
}
