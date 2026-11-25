/// Entitas produk khusus kasir dengan tepat 9 field sesuai kontrak 02 §4.
/// Tidak memuat field modal/laba (avg_cost, cost_snapshot, dll.).
class CashierProduct {
  final int id;
  final int? categoryId;
  final String? barcode;
  final String name;
  final int sellPrice;
  final int stockQty;
  final String unit;
  final String? imageUrl;
  final bool isActive;

  const CashierProduct({
    required this.id,
    this.categoryId,
    this.barcode,
    required this.name,
    required this.sellPrice,
    required this.stockQty,
    required this.unit,
    this.imageUrl,
    this.isActive = true,
  });

  CashierProduct copyWith({
    int? id,
    int? categoryId,
    String? barcode,
    String? name,
    int? sellPrice,
    int? stockQty,
    String? unit,
    String? imageUrl,
    bool? isActive,
  }) {
    return CashierProduct(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      sellPrice: sellPrice ?? this.sellPrice,
      stockQty: stockQty ?? this.stockQty,
      unit: unit ?? this.unit,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
    );
  }
}
