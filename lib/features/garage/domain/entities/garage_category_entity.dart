import 'package:equatable/equatable.dart';

/// Product category from the Garage catalog (`GET /categories`).
class GarageCategoryEntity extends Equatable {
  final int id;
  final String name;
  final String slug;

  const GarageCategoryEntity({required this.id, required this.name, required this.slug});

  @override
  List<Object?> get props => [id, name, slug];
}
