import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/prediction.dart';
import '../domain/repositories/prediction_repository.dart';
import 'prediction_api.dart';

/// Implementasi PredictionRepository yang memetakan galat Dio ke ApiException.
class PredictionRepositoryImpl implements PredictionRepository {
  final PredictionApi _api;

  PredictionRepositoryImpl(this._api);

  Never _handleError(Object error) {
    if (error is ApiException) {
      throw error;
    }
    if (error is DioException) {
      if (error.error is ApiException) {
        throw error.error as ApiException;
      }
      throw ApiException.fromDioException(error);
    }
    throw UnknownApiException(
      message: 'Terjadi kesalahan sistem: $error',
      originalError: error,
    );
  }

  @override
  Future<({List<Prediction> items, int currentPage, int lastPage, int total})>
  getPredictions({
    bool? needsRestock,
    int? supplierId,
    String? abc,
    int page = 1,
  }) async {
    try {
      final res = await _api.getPredictions(
        needsRestock: needsRestock,
        supplierId: supplierId,
        abc: abc,
        page: page,
      );
      return (
        items: res.items.cast<Prediction>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<PredictionDetail> getPredictionDetail(int productId) async {
    try {
      return await _api.getPredictionDetail(productId);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<List<VsActualPoint>> getVsActual({
    int? productId,
    int days = 14,
  }) async {
    try {
      final items = await _api.getVsActual(productId: productId, days: days);
      return items.cast<VsActualPoint>();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<AccuracySummary> getAccuracy() async {
    try {
      return await _api.getAccuracy();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<int> recompute() async {
    try {
      return await _api.recompute();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<FromSuggestionsResult> createDraftsFromSuggestions({
    int? supplierId,
    List<int>? productIds,
  }) async {
    try {
      return await _api.createDraftsFromSuggestions(
        supplierId: supplierId,
        productIds: productIds,
      );
    } catch (e) {
      _handleError(e);
    }
  }
}

final predictionApiProvider = Provider<PredictionApi>((ref) {
  return PredictionApi(ref.watch(dioProvider));
});

final predictionRepositoryProvider = Provider<PredictionRepository>((ref) {
  return PredictionRepositoryImpl(ref.watch(predictionApiProvider));
});
