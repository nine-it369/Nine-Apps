import 'package:equatable/equatable.dart';
import '../../domain/entities/mall_entities.dart';

abstract class MallEvent extends Equatable {
  const MallEvent();

  @override
  List<Object?> get props => [];
}

class InitMallEvent extends MallEvent {
  final int? warehouseId;

  const InitMallEvent({this.warehouseId});

  @override
  List<Object?> get props => [warehouseId];
}

class SelectMallWarehouseEvent extends MallEvent {
  final MallWarehouseEntity warehouse;

  const SelectMallWarehouseEvent(this.warehouse);

  @override
  List<Object?> get props => [warehouse];
}

/// Sign-in merges the guest cart into the account; sign-out empties it.
class MallSessionChangedEvent extends MallEvent {
  final bool isSignedIn;

  const MallSessionChangedEvent({required this.isSignedIn});

  @override
  List<Object?> get props => [isSignedIn];
}

class RefreshMallCartEvent extends MallEvent {
  const RefreshMallCartEvent();
}

class AddToCartEvent extends MallEvent {
  final MallProductEntity product;

  /// Chosen child variant; its id is what gets ordered.
  final MallProductVariantOptionEntity? variant;
  final int quantity;

  const AddToCartEvent({
    required this.product,
    this.variant,
    this.quantity = 1,
  });

  @override
  List<Object?> get props => [product, variant, quantity];
}

class UpdateCartQuantityEvent extends MallEvent {
  final int cartItemId;
  final int delta;

  const UpdateCartQuantityEvent({
    required this.cartItemId,
    required this.delta,
  });

  @override
  List<Object?> get props => [cartItemId, delta];
}

class ToggleCartItemSelectionEvent extends MallEvent {
  final int cartItemId;

  const ToggleCartItemSelectionEvent(this.cartItemId);

  @override
  List<Object?> get props => [cartItemId];
}

class ToggleAllCartSelectionEvent extends MallEvent {
  final bool isSelected;

  const ToggleAllCartSelectionEvent(this.isSelected);

  @override
  List<Object?> get props => [isSelected];
}

class RemoveCartItemEvent extends MallEvent {
  final int cartItemId;

  const RemoveCartItemEvent(this.cartItemId);

  @override
  List<Object?> get props => [cartItemId];
}

class RemoveSelectedCartItemsEvent extends MallEvent {
  const RemoveSelectedCartItemsEvent();
}

class ToggleMallCartKoinEvent extends MallEvent {
  final bool enabled;

  const ToggleMallCartKoinEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// After an order: the backend already emptied the checked lines of the account.
class MallOrderPlacedEvent extends MallEvent {
  const MallOrderPlacedEvent();
}

class ClearCartEvent extends MallEvent {
  const ClearCartEvent();
}

class TrackMallShipmentEvent extends MallEvent {
  final String awbOrOrderNumber;

  const TrackMallShipmentEvent(this.awbOrOrderNumber);

  @override
  List<Object?> get props => [awbOrOrderNumber];
}
