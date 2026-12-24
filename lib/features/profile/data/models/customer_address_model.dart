import '../../domain/entities/customer_address_entity.dart';

class CustomerAddressModel extends CustomerAddressEntity {
  const CustomerAddressModel({
    required super.id,
    required super.label,
    required super.recipientName,
    required super.phone,
    required super.fullAddress,
    super.city,
    super.province,
    super.postalCode,
    super.isPrimary,
  });

  factory CustomerAddressModel.fromJson(Map<String, dynamic> json) {
    return CustomerAddressModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      label: _labelOf(json['label']?.toString() ?? ''),
      recipientName: (json['recipientName'] ?? json['recipient_name'] ?? 'Penerima').toString(),
      phone: (json['recipientPhone'] ?? json['recipient_phone'] ?? json['phone'] ?? '').toString(),
      fullAddress: _withWard(json),
      city: (json['regencyName'] ?? json['city'])?.toString(),
      province: (json['provinceName'] ?? json['province'])?.toString(),
      postalCode: (json['postalCode'] ?? json['postal_code'])?.toString(),
      isPrimary: json['isPrimary'] as bool? ?? json['is_primary'] as bool? ?? false,
    );
  }

  /// The website stores labels in English.
  static String _labelOf(String raw) => switch (raw.toLowerCase()) {
        'home' || '' => 'Rumah',
        'office' => 'Kantor',
        'other' => 'Lainnya',
        _ => raw,
      };

  /// Street followed by ward and subdistrict, which come as separate fields.
  static String _withWard(Map<String, dynamic> json) => [
        json['fullAddress'] ?? json['full_address'] ?? json['address_line'],
        json['wardName'],
        json['subdistrictName'],
      ].map((part) => part?.toString().trim() ?? '').where((part) => part.isNotEmpty).join(', ');
}
