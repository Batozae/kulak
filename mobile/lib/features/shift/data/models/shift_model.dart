import '../../domain/entities/shift_entity.dart';
import 'shift_summary_model.dart';

/// DTO Model untuk sesi shift sesuai ShiftResource di Dokumen 02.
class ShiftModel extends ShiftEntity {
  const ShiftModel({
    required super.id,
    required super.businessId,
    required super.userId,
    super.openedAt,
    super.closedAt,
    required super.openingCash,
    super.expectedCash,
    super.countedCash,
    super.difference,
    required super.status,
    super.closedBy,
    super.closeNote,
    super.summary,
    super.createdAt,
    super.updatedAt,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) {
    ShiftSummaryModel? summary;
    if (json['summary'] is Map<String, dynamic>) {
      summary = ShiftSummaryModel.fromJson(
        json['summary'] as Map<String, dynamic>,
      );
    }

    return ShiftModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      openedAt: json['opened_at'] != null
          ? DateTime.tryParse(json['opened_at'].toString())
          : null,
      closedAt: json['closed_at'] != null
          ? DateTime.tryParse(json['closed_at'].toString())
          : null,
      openingCash: (json['opening_cash'] as num?)?.toInt() ?? 0,
      expectedCash: (json['expected_cash'] as num?)?.toInt(),
      countedCash: (json['counted_cash'] as num?)?.toInt(),
      difference: (json['difference'] as num?)?.toInt(),
      status: json['status'] as String? ?? 'open',
      closedBy: (json['closed_by'] as num?)?.toInt(),
      closeNote: json['close_note'] as String?,
      summary: summary,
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
    'user_id': userId,
    'opened_at': openedAt?.toIso8601String(),
    'closed_at': closedAt?.toIso8601String(),
    'opening_cash': openingCash,
    'expected_cash': expectedCash,
    'counted_cash': countedCash,
    'difference': difference,
    'status': status,
    'closed_by': closedBy,
    'close_note': closeNote,
    if (summary != null) 'summary': (summary as ShiftSummaryModel).toJson(),
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}
