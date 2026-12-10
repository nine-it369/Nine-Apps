import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.phone,
    super.email,
    super.imageUrl,
    required super.referralCode,
    super.nineKoinBalance = 0,
    super.isActive = true,
    super.isVerified = false,
  });

  /// Parses a customer payload. Identity fields are required: a payload
  /// without them is rejected instead of being filled with placeholder data.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['customer_id']) as num?;
    final name = (json['name'] ?? json['customer_name']) as String?;
    final phone = (json['phone'] ?? json['customer_phone']) as String?;
    if (id == null || name == null || name.trim().isEmpty || phone == null || phone.isEmpty) {
      throw const FormatException('Data akun dari server tidak lengkap.');
    }

    return UserModel(
      id: id.toInt(),
      name: name,
      phone: phone,
      email: (json['email'] ?? json['customer_email']) as String?,
      imageUrl: json['image_url'] as String?,
      referralCode: json['referral_code'] as String? ?? '',
      nineKoinBalance: (json['nine_koin_balance'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      isVerified: json['is_verified'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'image_url': imageUrl,
      'referral_code': referralCode,
      'nine_koin_balance': nineKoinBalance,
      'is_active': isActive,
      'is_verified': isVerified,
    };
  }
}
