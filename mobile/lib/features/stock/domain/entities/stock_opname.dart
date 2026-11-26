/// Item baris pada hasil stock opname.
class StockOpnameItem {
  final int productId;
  final String productName;
  final int systemQty;
  final int countedQty;
  final int diff;
  final String? reason;

  const StockOpnameItem({
    required this.productId,
    required this.productName,
    required this.systemQty,
    required this.countedQty,
    required this.diff,
    this.reason,
  });
}

/// Entitas stock opname dari GET/POST /stock/opnames.
class StockOpname {
  final int id;
  final String? note;
  final String? userName;
  final int? itemsCount;
  final List<StockOpnameItem> items;
  final DateTime? createdAt;

  const StockOpname({
    required this.id,
    this.note,
    this.userName,
    this.itemsCount,
    this.items = const [],
    this.createdAt,
  });
}
