/// Ringkasan nilai stok per kategori pada /inventory/summary.
class CategoryStockValue {
  final int categoryId;
  final String name;
  final int productsCount;
  final int stockValue;

  const CategoryStockValue({
    required this.categoryId,
    required this.name,
    required this.productsCount,
    required this.stockValue,
  });
}

/// Ringkasan produk dengan stok menipis pada /inventory/summary.
class LowStockProduct {
  final int productId;
  final String name;
  final String unit;
  final int stockQty;
  final int minStock;
  final int avgCost;

  const LowStockProduct({
    required this.productId,
    required this.name,
    required this.unit,
    required this.stockQty,
    required this.minStock,
    required this.avgCost,
  });
}

/// Entitas ringkasan inventaris dari GET /inventory/summary.
class InventorySummary {
  final int productsCount;
  final int totalStockValue;
  final int outOfStockCount;
  final int lowStockCount;
  final List<CategoryStockValue> valueByCategory;
  final List<LowStockProduct> lowStockProducts;

  const InventorySummary({
    required this.productsCount,
    required this.totalStockValue,
    required this.outOfStockCount,
    required this.lowStockCount,
    this.valueByCategory = const [],
    this.lowStockProducts = const [],
  });
}
