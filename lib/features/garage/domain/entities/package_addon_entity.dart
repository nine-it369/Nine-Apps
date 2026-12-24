import 'package:equatable/equatable.dart';

/// Optional extra offered with a package, e.g. "Upgrade Devil Eye RGB".
class PackageAddonEntity extends Equatable {
  /// `item_addon_id` in booking payloads.
  final int id;
  final String name;
  final String description;
  final int qty;
  final num price;
  final num discPrice;
  final bool isAvailable;

  /// Null when the add-on is a service and has no stock.
  final int? stock;

  /// Null when the add-on fits both EV and combustion vehicles.
  final bool? isEv;
  final int estimatedMinutes;

  /// Null when the add-on needs no installation service.
  final int? requiredTechnicians;

  const PackageAddonEntity({
    required this.id,
    required this.name,
    this.description = '',
    this.qty = 1,
    required this.price,
    this.discPrice = 0,
    this.isAvailable = true,
    this.stock,
    this.isEv,
    this.estimatedMinutes = 0,
    this.requiredTechnicians,
  });

  bool get isInStock => isAvailable && (stock == null || stock! >= qty);

  bool fits(bool vehicleIsEv) => isEv == null || isEv == vehicleIsEv;

  num get totalPrice => price * qty;
  num get totalNowPrice => (discPrice > 0 ? discPrice : price) * qty;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        qty,
        price,
        discPrice,
        isAvailable,
        stock,
        isEv,
        estimatedMinutes,
        requiredTechnicians,
      ];
}
