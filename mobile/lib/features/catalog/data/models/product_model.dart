/// Model data Produk sesuai kontrak ProductResource di 02_SYSTEM_DESIGN.
class ProductModel {
  final int id;
  final int businessId;
  final int categoryId;
  final int? supplierId;
  final String? barcode;
  final String name;
  final int sellPrice;
  final int? avgCost;
  final int stockQty;
  final String unit;
  final int? minStock;
  final int? targetCoverDays;
  final String? firstStockedAt;
  final String? imageUrl;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  const ProductModel({
    required this.id,
    required this.businessId,
    required this.categoryId,
    this.supplierId,
    this.barcode,
    required this.name,
    required this.sellPrice,
    this.avgCost,
    this.stockQty = 0,
    this.unit = 'pcs',
    this.minStock,
    this.targetCoverDays,
    this.firstStockedAt,
    this.imageUrl,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  /// True bila stok telah mencapai atau di bawah batas minimum (Dokumen 05 Bagian 5).
  bool get isLowStock => minStock != null && stockQty <= minStock!;

  /// True bila stok kosong sama sekali.
  bool get isOutOfStock => stockQty <= 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      categoryId: (json['category_id'] as num).toInt(),
      supplierId: (json['supplier_id'] as num?)?.toInt(),
      barcode: json['barcode'] as String?,
      name: json['name'] as String? ?? '',
      sellPrice: (json['sell_price'] as num?)?.toInt() ?? 0,
      avgCost: (json['avg_cost'] as num?)?.toInt(),
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      unit: json['unit'] as String? ?? 'pcs',
      minStock: (json['min_stock'] as num?)?.toInt(),
      targetCoverDays: (json['target_cover_days'] as num?)?.toInt(),
      firstStockedAt: json['first_stocked_at'] as String?,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'business_id': businessId,
    'category_id': categoryId,
    'supplier_id': supplierId,
    'barcode': barcode,
    'name': name,
    'sell_price': sellPrice,
    'avg_cost': avgCost,
    'stock_qty': stockQty,
    'unit': unit,
    'min_stock': minStock,
    'target_cover_days': targetCoverDays,
    'first_stocked_at': firstStockedAt,
    'image_url': imageUrl,
    'is_active': isActive,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  ProductModel copyWith({
    int? id,
    int? businessId,
    int? categoryId,
    int? supplierId,
    String? barcode,
    String? name,
    int? sellPrice,
    int? avgCost,
    int? stockQty,
    String? unit,
    int? minStock,
    int? targetCoverDays,
    String? firstStockedAt,
    String? imageUrl,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      categoryId: categoryId ?? this.categoryId,
      supplierId: supplierId ?? this.supplierId,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      sellPrice: sellPrice ?? this.sellPrice,
      avgCost: avgCost ?? this.avgCost,
      stockQty: stockQty ?? this.stockQty,
      unit: unit ?? this.unit,
      minStock: minStock ?? this.minStock,
      targetCoverDays: targetCoverDays ?? this.targetCoverDays,
      firstStockedAt: firstStockedAt ?? this.firstStockedAt,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
