import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'service_entity.dart';
import 'variant_entity.dart';

/// One product slot inside a package. When [variant] has children the customer
/// must choose one of them (e.g. "Ice Blue" for the Devil Eye slot).
class PackageVariantSlotEntity extends Equatable {
  final int variantId;
  final VariantEntity variant;
  final int qty;

  const PackageVariantSlotEntity({
    required this.variantId,
    required this.variant,
    this.qty = 1,
  });

  bool get needsChoice => variant.children.isNotEmpty;

  @override
  List<Object?> get props => [variantId, variant, qty];
}

class PackageEntity extends Equatable {
  /// Used when the backend sends no service breakdown for a package.
  static const int fallbackMinutes = 120;

  final int id;
  final String name;
  final String description;
  final num price;
  final num nowPrice;
  final num evPrice;
  final num evDiscPrice;
  final List<String> benefits;
  final bool isActive;
  final bool isAvailable;
  final String? thumbnailId;
  final List<PackageVariantSlotEntity> variantSlots;
  final List<ServiceEntity> services;

  const PackageEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.nowPrice,
    this.evPrice = 0,
    this.evDiscPrice = 0,
    this.benefits = const [],
    this.isActive = true,
    this.isAvailable = true,
    this.thumbnailId,
    this.variantSlots = const [],
    this.services = const [],
  });

  num effectivePrice(bool isEv) {
    if (isEv && evDiscPrice > 0) return evDiscPrice;
    if (isEv && evPrice > 0) return evPrice;
    return nowPrice > 0 ? nowPrice : price;
  }

  /// Price before promo, using the EV price list when it exists.
  num originalPrice(bool isEv) => isEv && evPrice > 0 ? evPrice : price;

  Iterable<ServiceEntity> _servicesFor(bool isEv) => services.where((s) => s.isEv == isEv);

  /// Sum of the services that apply to this vehicle, as the backend calculates it.
  int estimatedMinutes(bool isEv) {
    final total = _servicesFor(isEv).fold(0, (sum, s) => sum + s.estimatedMinutes);
    return total > 0 ? total : fallbackMinutes;
  }

  int requiredTechnicians(bool isEv) =>
      _servicesFor(isEv).fold(1, (most, s) => math.max(most, s.requiredTechnicians));

  int warrantyMonths(bool isEv) =>
      _servicesFor(isEv).fold(0, (most, s) => math.max(most, s.warrantyMonths));

  List<PackageVariantSlotEntity> get choiceSlots =>
      [for (final slot in variantSlots) if (slot.needsChoice) slot];

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        price,
        nowPrice,
        evPrice,
        evDiscPrice,
        benefits,
        isActive,
        isAvailable,
        thumbnailId,
        variantSlots,
        services,
      ];
}
