/// Ringkasan produk pada item prediksi.
class PredictionProduct {
  final int id;
  final String name;
  final int stockQty;
  final String unit;

  const PredictionProduct({
    required this.id,
    required this.name,
    required this.stockQty,
    required this.unit,
  });
}

/// Ringkasan supplier pada item prediksi.
class PredictionSupplier {
  final int id;
  final String name;

  const PredictionSupplier({
    required this.id,
    required this.name,
  });
}

/// Entitas prediksi stok & saran belanja (02 §4 & PredictionResource).
class Prediction {
  final PredictionProduct? product;
  final PredictionSupplier? supplier;
  final String? computedOn;
  final String model;
  final double dailyRate;
  final double? daysLeft;
  final int safetyStock;
  final int reorderPoint;
  final int suggestedQty;
  final int estCost;
  final String confidence;
  final bool fallbackUsed;
  final String abc;
  final bool needsRestock;

  const Prediction({
    this.product,
    this.supplier,
    this.computedOn,
    required this.model,
    required this.dailyRate,
    this.daysLeft,
    required this.safetyStock,
    required this.reorderPoint,
    required this.suggestedQty,
    required this.estCost,
    required this.confidence,
    required this.fallbackUsed,
    required this.abc,
    required this.needsRestock,
  });
}

/// Hasil evaluasi model backtest untuk suatu produk.
class PredictionBacktest {
  final String model;
  final double? mae;
  final double? wape;
  final bool selected;

  const PredictionBacktest({
    required this.model,
    this.mae,
    this.wape,
    required this.selected,
  });
}

/// Titik penjualan harian 30 hari terakhir pada detail prediksi.
class PredictionHistoryPoint {
  final String date;
  final int qtySold;
  final bool stockoutFlag;

  const PredictionHistoryPoint({
    required this.date,
    required this.qtySold,
    required this.stockoutFlag,
  });
}

/// Detail lengkap prediksi produk (/predictions/{product}).
class PredictionDetail {
  final Prediction prediction;
  final List<PredictionBacktest> backtests;
  final List<PredictionHistoryPoint> history;

  const PredictionDetail({
    required this.prediction,
    this.backtests = const [],
    this.history = const [],
  });
}

/// Titik perbandingan prediksi vs realisasi (/predictions/vs-actual).
class VsActualPoint {
  final String computedOn;
  final String model;
  final double predictedDailyRate;
  final double actualDailyAvg;
  final double absError;

  const VsActualPoint({
    required this.computedOn,
    required this.model,
    required this.predictedDailyRate,
    required this.actualDailyAvg,
    required this.absError,
  });
}

/// Baris akurasi model terpilih per produk (/predictions/accuracy).
class AccuracyItem {
  final int? productId;
  final String productName;
  final String model;
  final double? mae;
  final double? wape;
  final String? confidence;

  const AccuracyItem({
    this.productId,
    required this.productName,
    required this.model,
    this.mae,
    this.wape,
    this.confidence,
  });
}

class AccuracySummary {
  final List<AccuracyItem> items;
  final double? avgWape;

  const AccuracySummary({
    this.items = const [],
    this.avgWape,
  });
}

/// Ringkasan hasil pembuatan draf faktur dari saran belanja.
class FromSuggestionsResult {
  final int invoicesCreatedCount;
  final int skippedNoSupplierCount;
  final int skippedAlreadyDraftedCount;

  const FromSuggestionsResult({
    required this.invoicesCreatedCount,
    required this.skippedNoSupplierCount,
    required this.skippedAlreadyDraftedCount,
  });
}
