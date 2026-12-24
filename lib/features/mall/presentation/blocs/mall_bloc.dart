import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';
import 'mall_event.dart';
import 'mall_state.dart';

class MallBloc extends Bloc<MallEvent, MallState> {
  final GetMallHomeDataUseCase getMallHomeDataUseCase;
  final TrackMallShipmentUseCase trackMallShipmentUseCase;

  /// Null keeps the cart on the device only.
  final MallCartUseCases? cartUseCases;

  /// For the paged lists of the Mall screens (`MallCatalogCubit`).
  late final GetMallCatalogUseCase getCatalogUseCase =
      GetMallCatalogUseCase(getMallHomeDataUseCase.repository);

  Future<void> _cartQueue = Future<void>.value();
  int _pendingCartCalls = 0;

  /// Home content, cart and shipment tracking. Product lists with filters live in
  /// `MallCatalogCubit`, checkout in `MallCheckoutBloc` (SRP).
  MallBloc({
    required this.getMallHomeDataUseCase,
    required this.trackMallShipmentUseCase,
    this.cartUseCases,
  }) : super(const MallState()) {
    on<InitMallEvent>(_onInit);
    on<SelectMallWarehouseEvent>(_onSelectWarehouse);
    on<MallSessionChangedEvent>(_onSessionChanged);
    on<RefreshMallCartEvent>((event, emit) => _syncCart(emit));
    on<AddToCartEvent>(_onAddToCart);
    on<UpdateCartQuantityEvent>(_onUpdateCartQuantity);
    on<ToggleCartItemSelectionEvent>(_onToggleCartItemSelection);
    on<ToggleAllCartSelectionEvent>(_onToggleAllCartSelection);
    on<RemoveCartItemEvent>(_onRemoveCartItem);
    on<RemoveSelectedCartItemsEvent>(_onRemoveSelectedCartItems);
    on<ToggleMallCartKoinEvent>((event, emit) => emit(state.copyWith(useKoin: event.enabled)));
    on<MallOrderPlacedEvent>(_onOrderPlaced);
    on<ClearCartEvent>(_onClearCart);
    on<TrackMallShipmentEvent>(_onTrackShipment);
  }

  Future<void> _onInit(InitMallEvent event, Emitter<MallState> emit) async {
    emit(state.copyWith(status: MallStatus.loading));
    final warehouseId = event.warehouseId ?? state.selectedWarehouse?.id;
    final result = await getMallHomeDataUseCase.execute(
      GetMallHomeDataParams(warehouseId: warehouseId),
    );
    // Another warehouse was picked meanwhile: its own load will answer.
    final selected = state.selectedWarehouse?.id;
    if (selected != null && selected != warehouseId) return;
    result.fold(
      (failure) => emit(state.copyWith(
        status: MallStatus.error,
        errorMessage: failure.message,
      )),
      (data) => emit(state.copyWith(
        status: MallStatus.loaded,
        carousels: data.carousels,
        categories: data.categories,
        warehouses: data.warehouses,
        selectedWarehouse: data.activeWarehouse,
        catalog: data.catalog,
        newArrivals: data.newArrivals,
        popularProducts: data.popularProducts,
        highlights: data.highlights,
        flashSaleProducts: data.flashSaleProducts,
        videos: data.videos,
        vouchers: data.vouchers,
      )),
    );
  }

  void _onSelectWarehouse(SelectMallWarehouseEvent event, Emitter<MallState> emit) {
    if (event.warehouse.id == state.selectedWarehouse?.id) return;
    emit(state.copyWith(
      selectedWarehouse: event.warehouse,
      cartItems: _named(state.cartItems, event.warehouse.name),
      successMessage: 'Gudang pengiriman diubah ke ${event.warehouse.name}.',
    ));
    add(InitMallEvent(warehouseId: event.warehouse.id));
  }

  static List<CartItemEntity> _named(List<CartItemEntity> items, String? warehouse) =>
      warehouse == null
          ? items
          : [for (final item in items) item.copyWith(warehouseName: warehouse)];

  // ---- Cart -------------------------------------------------------------

  bool get _isRemoteCart => state.isSignedIn && cartUseCases != null;

  /// Lines not yet stored by the backend carry a negative id; sending one would
  /// address a cart line that is not ours.
  static bool _isStored(CartItemEntity item) => item.id > 0;

  /// Shows the change right away, then sends it. Calls run one after another, and
  /// the account's cart is read again once the last one is done, so prices, stock
  /// and ids always end up as the backend has them.
  Future<void> _syncCart(
    Emitter<MallState> emit, [
    Iterable<Future<Either<Failure, void>> Function(MallCartUseCases cart)> calls = const [],
  ]) async {
    final cart = cartUseCases;
    if (!_isRemoteCart || cart == null) return;
    _pendingCartCalls++;
    final previous = _cartQueue;
    final done = Completer<void>();
    _cartQueue = done.future;
    await previous;
    try {
      String? error;
      for (final call in calls) {
        (await call(cart)).fold((failure) => error = failure.message, (_) {});
      }
      _pendingCartCalls--;
      if (error != null && !emit.isDone) emit(state.copyWith(errorMessage: error));
      if (_pendingCartCalls > 0) return;
      final loaded = await cart.load();
      if (_pendingCartCalls > 0 || !_isRemoteCart || emit.isDone) return;
      loaded.fold(
        (failure) => emit(state.copyWith(errorMessage: error ?? failure.message)),
        (items) => emit(state.copyWith(
          cartItems: _named(items, state.selectedWarehouse?.name),
          errorMessage: error,
        )),
      );
    } finally {
      done.complete();
    }
  }

  Future<void> _onSessionChanged(
    MallSessionChangedEvent event,
    Emitter<MallState> emit,
  ) async {
    if (event.isSignedIn == state.isSignedIn) return;
    if (!event.isSignedIn) {
      emit(state.copyWith(isSignedIn: false, cartItems: const [], useKoin: false));
      return;
    }
    final guestItems = state.cartItems;
    emit(state.copyWith(isSignedIn: true));
    await _syncCart(emit, [
      for (final item in guestItems) (cart) => cart.add(item),
    ]);
  }

  Future<void> _onAddToCart(AddToCartEvent event, Emitter<MallState> emit) async {
    final items = List<CartItemEntity>.of(state.cartItems);
    final added = CartItemEntity(
      id: items.fold(0, (min, i) => i.id < min ? i.id : min) - 1,
      product: event.product,
      variant: event.variant,
      quantity: event.quantity,
      warehouseName: state.selectedWarehouse?.name ?? 'Gudang Utama',
    );
    final index = items.indexWhere((i) => !i.isPackage && i.variantId == added.variantId);
    if (index >= 0) {
      items[index] = items[index].copyWith(quantity: items[index].quantity + event.quantity);
    } else {
      items.add(added);
    }
    emit(state.copyWith(
      cartItems: items,
      successMessage: '${event.product.name} ditambahkan ke keranjang.',
    ));
    await _syncCart(emit, [(cart) => cart.add(added)]);
  }

  Future<void> _onUpdateCartQuantity(
    UpdateCartQuantityEvent event,
    Emitter<MallState> emit,
  ) async {
    final current = state.cartItems.where((i) => i.id == event.cartItemId).firstOrNull;
    final quantity = (current?.quantity ?? 0) + event.delta;
    if (current == null || quantity < 1) return;
    _replace(emit, (i) => i.id == current.id ? i.copyWith(quantity: quantity) : i);
    await _syncCart(emit, [
      if (_isStored(current)) (cart) => cart.updateQuantity(current.id, quantity),
    ]);
  }

  Future<void> _onToggleCartItemSelection(
    ToggleCartItemSelectionEvent event,
    Emitter<MallState> emit,
  ) async {
    final current = state.cartItems.where((i) => i.id == event.cartItemId).firstOrNull;
    if (current == null) return;
    final checked = !current.isSelected;
    _replace(emit, (i) => i.id == current.id ? i.copyWith(isSelected: checked) : i);
    await _syncCart(emit, [
      if (_isStored(current)) (cart) => cart.setChecked(current.id, isChecked: checked),
    ]);
  }

  Future<void> _onToggleAllCartSelection(
    ToggleAllCartSelectionEvent event,
    Emitter<MallState> emit,
  ) async {
    final changed = state.cartItems.where((i) => i.isSelected != event.isSelected).toList();
    _replace(emit, (i) => i.copyWith(isSelected: event.isSelected));
    await _syncCart(emit, [
      for (final item in changed.where(_isStored))
        (cart) => cart.setChecked(item.id, isChecked: event.isSelected),
    ]);
  }

  void _replace(Emitter<MallState> emit, CartItemEntity Function(CartItemEntity) change) =>
      emit(state.copyWith(cartItems: state.cartItems.map(change).toList()));

  Future<void> _onRemoveCartItem(RemoveCartItemEvent event, Emitter<MallState> emit) =>
      _removeWhere(emit, (i) => i.id == event.cartItemId);

  Future<void> _onRemoveSelectedCartItems(
    RemoveSelectedCartItemsEvent event,
    Emitter<MallState> emit,
  ) =>
      _removeWhere(emit, (i) => i.isSelected);

  Future<void> _onClearCart(ClearCartEvent event, Emitter<MallState> emit) =>
      _removeWhere(emit, (_) => true);

  Future<void> _removeWhere(
    Emitter<MallState> emit,
    bool Function(CartItemEntity) shouldRemove,
  ) async {
    final removed = state.cartItems.where(shouldRemove).toList();
    if (removed.isEmpty) return;
    emit(state.copyWith(
      cartItems: state.cartItems.where((i) => !shouldRemove(i)).toList(),
    ));
    await _syncCart(emit, [for (final item in removed.where(_isStored)) (cart) => cart.remove(item.id)]);
  }

  Future<void> _onOrderPlaced(MallOrderPlacedEvent event, Emitter<MallState> emit) async {
    emit(state.copyWith(
      cartItems: state.cartItems.where((i) => !i.isSelected).toList(),
      useKoin: false,
    ));
    await _syncCart(emit);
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
