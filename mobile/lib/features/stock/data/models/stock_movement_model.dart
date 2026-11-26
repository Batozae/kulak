import '../../domain/entities/stock_movement.dart';

class StockMovementModel extends StockMovement {
  const StockMovementModel({
    required super.id,
    super.productId,
    required super.productName,
    required super.productUnit,
    required super.type,
    required super.qtyChange,
    required super.unitCost,
    required super.stockAfter,
    super.reason,
    super.refType,
    super.refId,
    super.userName,
    super.createdAt,
  });

  factory StockMovementModel.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    final user = json['user'] as Map<String, dynamic>?;

    return StockMovementModel(
      id: (json['id'] as num).toInt(),
      productId: (product?['id'] as num?)?.toInt(),
      productName: product?['name'] as String? ?? '-',
      productUnit: product?['unit'] as String? ?? 'pcs',
      type: json['type'] as String? ?? 'manual',
      qtyChange: (json['qty_change'] as num?)?.toInt() ?? 0,
      unitCost: (json['unit_cost'] as num?)?.toInt() ?? 0,
      stockAfter: (json['stock_after'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String?,
      refType: json['ref_type'] as String?,
      refId: (json['ref_id'] as num?)?.toInt(),
      userName: user?['name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
