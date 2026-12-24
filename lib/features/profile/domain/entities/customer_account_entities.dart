import 'package:equatable/equatable.dart';

/// Province, city, subdistrict or ward offered while filling in an address.
class RegionEntity extends Equatable {
  final int id;
  final String name;

  const RegionEntity({required this.id, required this.name});

  @override
  List<Object?> get props => [id, name];
}

enum RegionLevel { province, regency, subdistrict, ward }

/// A new shipping address, ready to be saved.
class AddressDraftEntity extends Equatable {
  final int provinceId;
  final int regencyId;
  final int subdistrictId;
  final int wardId;
  final String label;
  final String recipientName;
  final String recipientPhone;
  final String fullAddress;
  final String postalCode;
  final bool isPrimary;

  const AddressDraftEntity({
    required this.provinceId,
    required this.regencyId,
    required this.subdistrictId,
    required this.wardId,
    required this.label,
    required this.recipientName,
    required this.recipientPhone,
    required this.fullAddress,
    required this.postalCode,
    this.isPrimary = false,
  });

  @override
  List<Object?> get props => [
        provinceId,
        regencyId,
        subdistrictId,
        wardId,
        label,
        recipientName,
        recipientPhone,
        fullAddress,
        postalCode,
        isPrimary,
      ];
}

/// One line of the N-Coins ledger. [amount] is negative when coins were spent.
class KoinTransactionEntity extends Equatable {
  final int id;
  final int amount;
  final String description;
  final DateTime? createdAt;

  const KoinTransactionEntity({
    required this.id,
    required this.amount,
    required this.description,
    this.createdAt,
  });

  @override
  List<Object?> get props => [id, amount, description, createdAt];
}
