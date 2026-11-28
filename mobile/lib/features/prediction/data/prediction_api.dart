import 'package:dio/dio.dart';

import 'models/prediction_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint prediksi & saran belanja (02 §4).
class PredictionApi {
  final Dio _dio;

  const PredictionApi(this._dio);

  Future<
    ({
      List<PredictionModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getPredictions({
    bool? needsRestock,
    int? supplierId,
    String? abc,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      if (needsRestock == true) 'needs_restock': 1,
      'supplier_id': ?supplierId,
      if (abc != null && abc.isNotEmpty) 'abc': abc,
    };

    final response = await _dio.get(
      '/predictions',
      queryParameters: queryParams,
    );
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => PredictionModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<PredictionDetailModel> getPredictionDetail(int productId) async {
    final response = await _dio.get('/predictions/$productId');
    final body = response.data as Map<String, dynamic>;
    return PredictionDetailModel.fromJson(
      body['data'] as Map<String, dynamic>,
    );
  }

  Future<List<VsActualPointModel>> getVsActual({
    int? productId,
    int days = 14,
  }) async {
    final queryParams = <String, dynamic>{
      'days': days,
      'product_id': ?productId,
    };
    final response = await _dio.get(
      '/predictions/vs-actual',
      queryParameters: queryParams,
    );
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    return rawList
        .map((e) => VsActualPointModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AccuracySummaryModel> getAccuracy() async {
    final response = await _dio.get('/predictions/accuracy');
    return AccuracySummaryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<int> recompute() async {
    final response = await _dio.post('/predictions/recompute');
    final body = response.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>? ?? const {};
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  Future<FromSuggestionsResultModel> createDraftsFromSuggestions({
    int? supplierId,
    List<int>? productIds,
  }) async {
    final payload = <String, dynamic>{
      'supplier_id': ?supplierId,
      if (productIds != null && productIds.isNotEmpty)
        'product_ids': productIds,
    };
    final response = await _dio.post(
      '/purchase-invoices/from-suggestions',
      data: payload,
    );
    return FromSuggestionsResultModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
