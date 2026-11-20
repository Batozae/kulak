/// Model data Kategori sesuai kontrak CategoryResource di 02_SYSTEM_DESIGN.
class CategoryModel {
  final int id;
  final int businessId;
  final String name;
  final int productsCount;
  final String? createdAt;
  final String? updatedAt;

  const CategoryModel({
    required this.id,
    required this.businessId,
    required this.name,
    this.productsCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'business_id': businessId,
    'name': name,
    'products_count': productsCount,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  CategoryModel copyWith({
    int? id,
    int? businessId,
    String? name,
    int? productsCount,
    String? createdAt,
    String? updatedAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      productsCount: productsCount ?? this.productsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
