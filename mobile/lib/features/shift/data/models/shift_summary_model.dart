import '../../domain/entities/shift_summary_entity.dart';

/// DTO Model untuk ringkasan mutasi kas shift aktif.
class ShiftSummaryModel extends ShiftSummaryEntity {
  const ShiftSummaryModel({
    required super.openingCash,
    required super.cashSales,
    required super.cashIn,
    required super.cashOut,
    required super.refund,
  });

  factory ShiftSummaryModel.fromJson(Map<String, dynamic> json) {
    return ShiftSummaryModel(
      openingCash: (json['opening_cash'] as num?)?.toInt() ?? 0,
      cashSales: (json['cash_sales'] as num?)?.toInt() ?? 0,
      cashIn: (json['cash_in'] as num?)?.toInt() ?? 0,
      cashOut: (json['cash_out'] as num?)?.toInt() ?? 0,
      refund: (json['refund'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'opening_cash': openingCash,
    'cash_sales': cashSales,
    'cash_in': cashIn,
    'cash_out': cashOut,
    'refund': refund,
  };
}
