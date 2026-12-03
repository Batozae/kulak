import '../../domain/entities/cash_movement_entity.dart';

/// DTO Model untuk mutasi kas sesuai CashMovementResource di Dokumen 02.
class CashMovementModel extends CashMovementEntity {
  const CashMovementModel({
    required super.id,
    required super.businessId,
    required super.shiftId,
    required super.type,
    required super.amount,
    super.reason,
    super.refType,
    super.refId,
    super.createdAt,
    super.updatedAt,
  });

  factory CashMovementModel.fromJson(Map<String, dynamic> json) {
    return CashMovementModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      shiftId: (json['shift_id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'in',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String?,
      refType: json['ref_type'] as String?,
      refId: (json['ref_id'] as num?)?.toInt(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'business_id': businessId,
    'shift_id': shiftId,
    'type': type,
    'amount': amount,
    'reason': reason,
    'ref_type': refType,
    'ref_id': refId,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}
