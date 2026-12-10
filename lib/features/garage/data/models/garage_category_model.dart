import '../../domain/entities/garage_category_entity.dart';

class GarageCategoryModel extends GarageCategoryEntity {
  const GarageCategoryModel({required super.id, required super.name, required super.slug});

  factory GarageCategoryModel.fromJson(Map<String, dynamic> json) => GarageCategoryModel(
        id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
        name: json['name']?.toString() ?? '',
        slug: json['slug']?.toString() ?? '',
      );
}
