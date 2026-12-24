import 'package:equatable/equatable.dart';

class FamilyMemberEntity extends Equatable {
  final String name;
  final String relation;
  final String phone;
  final bool isOwner;

  const FamilyMemberEntity({
    required this.name,
    required this.relation,
    required this.phone,
    this.isOwner = false,
  });

  String get initials => name
      .split(' ')
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();

  @override
  List<Object?> get props => [name, relation, phone, isOwner];
}

class FamilyCircleEntity extends Equatable {
  final String name;
  final List<FamilyMemberEntity> members;

  const FamilyCircleEntity({required this.name, required this.members});

  @override
  List<Object?> get props => [name, members];
}

class WarrantyPassportEntity extends Equatable {
  final String number;
  final int months;
  final String unit;
  final String validUntil;
  final String coverage;
  final List<String> history;

  const WarrantyPassportEntity({
    required this.number,
    required this.months,
    required this.unit,
    required this.validUntil,
    required this.coverage,
    required this.history,
  });

  @override
  List<Object?> get props => [number, months, unit, validUntil, coverage, history];
}

class HealthMetricEntity extends Equatable {
  final String label;
  final String value;
  final double ratio;
  final bool isHighlighted;

  const HealthMetricEntity({
    required this.label,
    required this.value,
    required this.ratio,
    this.isHighlighted = false,
  });

  @override
  List<Object?> get props => [label, value, ratio, isHighlighted];
}

class VehicleHealthEntity extends Equatable {
  final int score;
  final List<HealthMetricEntity> metrics;

  const VehicleHealthEntity({required this.score, required this.metrics});

  @override
  List<Object?> get props => [score, metrics];
}

/// Account features whose backend does not exist yet. A null part means the
/// feature is not available, and its screen says "Segera Hadir".
class AccountExtrasEntity extends Equatable {
  final FamilyCircleEntity? family;
  final WarrantyPassportEntity? warranty;
  final VehicleHealthEntity? health;

  const AccountExtrasEntity({this.family, this.warranty, this.health});

  @override
  List<Object?> get props => [family, warranty, health];
}
