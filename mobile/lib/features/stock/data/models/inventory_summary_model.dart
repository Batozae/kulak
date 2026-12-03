import '../../domain/entities/inventory_summary.dart';

class CategoryStockValueModel extends CategoryStockValue {
  const CategoryStockValueModel({
    required super.categoryId,
    required super.name,
    required super.productsCount,
    required super.stockValue,
  });

  factory CategoryStockValueModel.fromJson(Map<String, dynamic> json) {
    return CategoryStockValueModel(
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
      stockValue: (json['stock_value'] as num?)?.toInt() ?? 0,
    );
  }
}

class LowStockProductModel extends LowStockProduct {
  const LowStockProductModel({
    required super.productId,
    required super.name,
    required super.unit,
    required super.stockQty,
    required super.minStock,
    required super.avgCost,
  });

  factory LowStockProductModel.fromJson(Map<String, dynamic> json) {
    return LowStockProductModel(
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      unit: json['unit'] as String? ?? 'pcs',
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      minStock: (json['min_stock'] as num?)?.toInt() ?? 0,
      avgCost: (json['avg_cost'] as num?)?.toInt() ?? 0,
    );
  }
}

class InventorySummaryModel extends InventorySummary {
  const InventorySummaryModel({
    required super.productsCount,
    required super.totalStockValue,
    required super.outOfStockCount,
    required super.lowStockCount,
    super.valueByCategory,
    super.lowStockProducts,
  });

  factory InventorySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawCategories =
        json['value_by_category'] as List<dynamic>? ?? const [];
    final rawLow = json['low_stock_products'] as List<dynamic>? ?? const [];

    return InventorySummaryModel(
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
      totalStockValue: (json['total_stock_value'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['out_of_stock_count'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['low_stock_count'] as num?)?.toInt() ?? 0,
      valueByCategory: rawCategories
          .map(
            (e) => CategoryStockValueModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      lowStockProducts: rawLow
          .map((e) => LowStockProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
