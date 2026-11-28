import '../../domain/entities/prediction.dart';

class PredictionProductModel extends PredictionProduct {
  const PredictionProductModel({
    required super.id,
    required super.name,
    required super.stockQty,
    required super.unit,
  });

  factory PredictionProductModel.fromJson(Map<String, dynamic> json) {
    return PredictionProductModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      unit: json['unit'] as String? ?? 'pcs',
    );
  }
}

class PredictionSupplierModel extends PredictionSupplier {
  const PredictionSupplierModel({
    required super.id,
    required super.name,
  });

  factory PredictionSupplierModel.fromJson(Map<String, dynamic> json) {
    return PredictionSupplierModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

/// DTO prediksi sesuai PredictionResource.
class PredictionModel extends Prediction {
  const PredictionModel({
    super.product,
    super.supplier,
    super.computedOn,
    required super.model,
    required super.dailyRate,
    super.daysLeft,
    required super.safetyStock,
    required super.reorderPoint,
    required super.suggestedQty,
    required super.estCost,
    required super.confidence,
    required super.fallbackUsed,
    required super.abc,
    required super.needsRestock,
  });

  factory PredictionModel.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'] as Map<String, dynamic>?;
    final supplierJson = json['supplier'] as Map<String, dynamic>?;

    return PredictionModel(
      product: productJson != null
          ? PredictionProductModel.fromJson(productJson)
          : null,
      supplier: supplierJson != null
          ? PredictionSupplierModel.fromJson(supplierJson)
          : null,
      computedOn: json['computed_on'] as String?,
      model: json['model'] as String? ?? '-',
      dailyRate: (json['daily_rate'] as num?)?.toDouble() ?? 0.0,
      daysLeft: (json['days_left'] as num?)?.toDouble(),
      safetyStock: (json['safety_stock'] as num?)?.toInt() ?? 0,
      reorderPoint: (json['reorder_point'] as num?)?.toInt() ?? 0,
      suggestedQty: (json['suggested_qty'] as num?)?.toInt() ?? 0,
      estCost: (json['est_cost'] as num?)?.toInt() ?? 0,
      confidence: json['confidence'] as String? ?? 'low',
      fallbackUsed: json['fallback_used'] as bool? ?? false,
      abc: json['abc'] as String? ?? 'C',
      needsRestock: json['needs_restock'] as bool? ?? false,
    );
  }
}

class PredictionBacktestModel extends PredictionBacktest {
  const PredictionBacktestModel({
    required super.model,
    super.mae,
    super.wape,
    required super.selected,
  });

  factory PredictionBacktestModel.fromJson(Map<String, dynamic> json) {
    return PredictionBacktestModel(
      model: json['model'] as String? ?? '-',
      mae: (json['mae'] as num?)?.toDouble(),
      wape: (json['wape'] as num?)?.toDouble(),
      selected: json['selected'] as bool? ?? false,
    );
  }
}

class PredictionHistoryPointModel extends PredictionHistoryPoint {
  const PredictionHistoryPointModel({
    required super.date,
    required super.qtySold,
    required super.stockoutFlag,
  });

  factory PredictionHistoryPointModel.fromJson(Map<String, dynamic> json) {
    return PredictionHistoryPointModel(
      date: json['date'] as String? ?? '',
      qtySold: (json['qty_sold'] as num?)?.toInt() ?? 0,
      stockoutFlag: json['stockout_flag'] as bool? ?? false,
    );
  }
}

class PredictionDetailModel extends PredictionDetail {
  const PredictionDetailModel({
    required super.prediction,
    super.backtests,
    super.history,
  });

  factory PredictionDetailModel.fromJson(Map<String, dynamic> json) {
    final rawBacktests = json['backtests'] as List<dynamic>? ?? const [];
    final rawHistory = json['history'] as List<dynamic>? ?? const [];

    return PredictionDetailModel(
      prediction: PredictionModel.fromJson(json),
      backtests: rawBacktests
          .map(
            (e) => PredictionBacktestModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      history: rawHistory
          .map(
            (e) => PredictionHistoryPointModel.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }
}

class VsActualPointModel extends VsActualPoint {
  const VsActualPointModel({
    required super.computedOn,
    required super.model,
    required super.predictedDailyRate,
    required super.actualDailyAvg,
    required super.absError,
  });

  factory VsActualPointModel.fromJson(Map<String, dynamic> json) {
    return VsActualPointModel(
      computedOn: json['computed_on'] as String? ?? '',
      model: json['model'] as String? ?? '-',
      predictedDailyRate:
          (json['predicted_daily_rate'] as num?)?.toDouble() ?? 0.0,
      actualDailyAvg: (json['actual_daily_avg'] as num?)?.toDouble() ?? 0.0,
      absError: (json['abs_error'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AccuracyItemModel extends AccuracyItem {
  const AccuracyItemModel({
    super.productId,
    required super.productName,
    required super.model,
    super.mae,
    super.wape,
    super.confidence,
  });

  factory AccuracyItemModel.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'] as Map<String, dynamic>?;
    return AccuracyItemModel(
      productId: (productJson?['id'] as num?)?.toInt(),
      productName: productJson?['name'] as String? ?? '-',
      model: json['model'] as String? ?? '-',
      mae: (json['mae'] as num?)?.toDouble(),
      wape: (json['wape'] as num?)?.toDouble(),
      confidence: json['confidence'] as String?,
    );
  }
}

class AccuracySummaryModel extends AccuracySummary {
  const AccuracySummaryModel({super.items, super.avgWape});

  factory AccuracySummaryModel.fromJson(Map<String, dynamic> body) {
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return AccuracySummaryModel(
      items: rawList
          .map((e) => AccuracyItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      avgWape: (meta['avg_wape'] as num?)?.toDouble(),
    );
  }
}

class FromSuggestionsResultModel extends FromSuggestionsResult {
  const FromSuggestionsResultModel({
    required super.invoicesCreatedCount,
    required super.skippedNoSupplierCount,
    required super.skippedAlreadyDraftedCount,
  });

  static int _countField(dynamic value) {
    if (value is num) return value.toInt();
    if (value is List) return value.length;
    return 0;
  }

  factory FromSuggestionsResultModel.fromJson(Map<String, dynamic> body) {
    final data = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return FromSuggestionsResultModel(
      invoicesCreatedCount: data.length,
      skippedNoSupplierCount: _countField(meta['skipped_no_supplier']),
      skippedAlreadyDraftedCount: _countField(meta['skipped_already_drafted']),
    );
  }
}
