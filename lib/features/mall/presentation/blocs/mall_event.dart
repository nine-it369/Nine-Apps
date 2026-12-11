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

class FilterMallCategoryEvent extends MallEvent {
  final int? categoryId;

  const FilterMallCategoryEvent(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

class SearchMallProductEvent extends MallEvent {
  final String query;

  const SearchMallProductEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class ChangeMallSortEvent extends MallEvent {
  final MallSortOption sortOption;

  const ChangeMallSortEvent(this.sortOption);

  @override
  List<Object?> get props => [sortOption];
}

class AddToCartEvent extends MallEvent {
  final MallProductEntity product;
  final int quantity;
  final bool withInstallation;
  final String? selectedVariantName;

  const AddToCartEvent({
    required this.product,
    this.quantity = 1,
    this.withInstallation = false,
    this.selectedVariantName,
  });

  @override
  List<Object?> get props => [
        product,
        quantity,
        withInstallation,
        selectedVariantName,
      ];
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

class ClearCartEvent extends MallEvent {
  const ClearCartEvent();
}

class TrackMallShipmentEvent extends MallEvent {
  final String awbOrOrderNumber;

  const TrackMallShipmentEvent(this.awbOrOrderNumber);

  @override
  List<Object?> get props => [awbOrOrderNumber];
}
