import '../entities/prediction.dart';

/// Kontrak repository modul prediksi (Dokumen 05 Bagian 2).
abstract class PredictionRepository {
  Future<({List<Prediction> items, int currentPage, int lastPage, int total})>
  getPredictions({
    bool? needsRestock,
    int? supplierId,
    String? abc,
    int page = 1,
  });

  Future<PredictionDetail> getPredictionDetail(int productId);

  Future<List<VsActualPoint>> getVsActual({int? productId, int days = 14});

  Future<AccuracySummary> getAccuracy();

  Future<int> recompute();

  Future<FromSuggestionsResult> createDraftsFromSuggestions({
    int? supplierId,
    List<int>? productIds,
  });
}
