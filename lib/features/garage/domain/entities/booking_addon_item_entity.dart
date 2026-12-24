import 'package:equatable/equatable.dart';

/// An add-on chosen for a package, as sent in `addon_items`.
class BookingAddonItemEntity extends Equatable {
  final int itemAddonId;
  final int? packageId;
  final int qty;

  const BookingAddonItemEntity({required this.itemAddonId, this.packageId, this.qty = 1});

  Map<String, dynamic> toJson() => {
        'item_addon_id': itemAddonId,
        'package_id': ?packageId,
        'qty': qty,
      };

  @override
  List<Object?> get props => [itemAddonId, packageId, qty];
}
