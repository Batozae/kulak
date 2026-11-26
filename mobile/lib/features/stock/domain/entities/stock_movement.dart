/// Entitas pergerakan stok dari GET /stock/movements dan POST /stock/adjustments.
class StockMovement {
  final int id;
  final int? productId;
  final String productName;
  final String productUnit;
  final String type;
  final int qtyChange;
  final int unitCost;
  final int stockAfter;
  final String? reason;
  final String? refType;
  final int? refId;
  final String? userName;
  final DateTime? createdAt;

  const StockMovement({
    required this.id,
    this.productId,
    required this.productName,
    required this.productUnit,
    required this.type,
    required this.qtyChange,
    required this.unitCost,
    required this.stockAfter,
    this.reason,
    this.refType,
    this.refId,
    this.userName,
    this.createdAt,
  });
}
