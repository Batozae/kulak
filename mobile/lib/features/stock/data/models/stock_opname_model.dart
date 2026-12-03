import '../../domain/entities/stock_opname.dart';

class StockOpnameItemModel extends StockOpnameItem {
  const StockOpnameItemModel({
    required super.productId,
    required super.productName,
    required super.systemQty,
    required super.countedQty,
    required super.diff,
    super.reason,
  });

  factory StockOpnameItemModel.fromJson(Map<String, dynamic> json) {
    return StockOpnameItemModel(
      productId: (json['product_id'] as num).toInt(),
      productName: json['product_name'] as String? ?? '-',
      systemQty: (json['system_qty'] as num?)?.toInt() ?? 0,
      countedQty: (json['counted_qty'] as num?)?.toInt() ?? 0,
      diff: (json['diff'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String?,
    );
  }
}

class StockOpnameModel extends StockOpname {
  const StockOpnameModel({
    required super.id,
    super.note,
    super.userName,
    super.itemsCount,
    super.items,
    super.createdAt,
  });

  factory StockOpnameModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final rawItems = json['items'] as List<dynamic>?;

    return StockOpnameModel(
      id: (json['id'] as num).toInt(),
      note: json['note'] as String?,
      userName: user?['name'] as String?,
      itemsCount: (json['items_count'] as num?)?.toInt(),
      items: rawItems == null
          ? const []
          : rawItems
                .map(
                  (e) =>
                      StockOpnameItemModel.fromJson(e as Map<String, dynamic>),
                )
                .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
