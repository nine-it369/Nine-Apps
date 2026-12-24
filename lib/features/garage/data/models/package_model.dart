import '../../domain/entities/package_entity.dart';
import 'service_model.dart';
import 'variant_model.dart';

class PackageModel extends PackageEntity {
  const PackageModel({
    required super.id,
    required super.name,
    required super.description,
    required super.price,
    required super.nowPrice,
    super.evPrice = 0,
    super.evDiscPrice = 0,
    super.benefits = const [],
    super.isActive = true,
    super.isAvailable = true,
    super.thumbnailId,
    super.variantSlots = const [],
    super.services = const [],
  });

  static num _num(Object? v) => v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0;
  static int _int(Object? v) => _num(v).toInt();
  static List<Object?> _list(Object? v) => v is List ? v : const [];

  factory PackageModel.fromJson(Map<String, dynamic> json) {
    final benefits = [
      for (final item in _list(json['benefits']))
        (item is Map ? item['value'] ?? item['label'] : item)?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).toList();

    final slots = <PackageVariantSlotEntity>[];
    for (final item in _list(json['variants'])) {
      if (item is! Map || item['variant'] is! Map) continue;
      final variant = VariantModel.fromJson(Map<String, dynamic>.from(item['variant'] as Map));
      final id = _int(item['variant_id']);
      final qty = _int(item['qty']);
      slots.add(PackageVariantSlotEntity(
        variantId: id > 0 ? id : variant.id,
        variant: variant,
        qty: qty > 0 ? qty : 1,
      ));
    }

    final services = [
      for (final item in _list(json['services']))
        if (item is Map && item['service'] is Map)
          ServiceModel.fromJson(Map<String, dynamic>.from(item['service'] as Map)),
    ];

    final thumbnail = json['thumbnail_id']?.toString() ?? '';
    return PackageModel(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: _num(json['price']),
      nowPrice: _num(json['now_price']),
      evPrice: _num(json['ev_price']),
      evDiscPrice: _num(json['ev_disc_price']),
      benefits: benefits,
      isActive: json['is_active'] != false,
      isAvailable: json['is_available'] != false,
      thumbnailId: thumbnail.isEmpty ? null : thumbnail,
      variantSlots: slots,
      services: services,
    );
  }
}
