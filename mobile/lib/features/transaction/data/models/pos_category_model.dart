import '../../domain/entities/pos_category.dart';

/// DTO kategori untuk filter katalog kasir.
class PosCategoryModel extends PosCategory {
  const PosCategoryModel({
    required super.id,
    required super.name,
  });

  factory PosCategoryModel.fromJson(Map<String, dynamic> json) {
    return PosCategoryModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}
