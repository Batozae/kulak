import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import 'models/report_models.dart';
import 'report_api.dart';

/// Repository konkret modul Laporan & Audit Log (modul ringkas, 05_FRONTEND §2).
class ReportRepository {
  final ReportApi _api;

  ReportRepository(this._api);

  Never _handleError(Object error) {
    if (error is ApiException) throw error;
    if (error is DioException) {
      if (error.error is ApiException) throw error.error as ApiException;
      throw ApiException.fromDioException(error);
    }
    throw UnknownApiException(
      message: 'Terjadi kesalahan sistem: $error',
      originalError: error,
    );
  }

  Future<ReportSummaryModel> getSummary({
    required String from,
    required String to,
  }) async {
    try {
      return await _api.getSummary(from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ReportComparisonModel> getComparison({
    required String from,
    required String to,
  }) async {
    try {
      return await _api.getComparison(from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<List<TrendPointModel>> getTrend({
    required String from,
    required String to,
    String granularity = 'day',
  }) async {
    try {
      return await _api.getTrend(from: from, to: to, granularity: granularity);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ByCategoryReportModel> getByCategory({
    required String from,
    required String to,
  }) async {
    try {
      return await _api.getByCategory(from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<List<ProductSoldModel>> getProductsSold({
    required String from,
    required String to,
    String sort = 'qty',
    int limit = 30,
  }) async {
    try {
      return await _api.getProductsSold(
        from: from,
        to: to,
        sort: sort,
        limit: limit,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<DiscountsReportModel> getDiscounts({
    required String from,
    required String to,
  }) async {
    try {
      return await _api.getDiscounts(from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<VoidsReportModel> getVoids({
    required String from,
    required String to,
    int page = 1,
  }) async {
    try {
      return await _api.getVoids(from: from, to: to, page: page);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CashReportModel> getCash({
    required String from,
    required String to,
  }) async {
    try {
      return await _api.getCash(from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<AuditLogPageModel> getAuditLogs({
    required String from,
    required String to,
    String? action,
    int? userId,
    int page = 1,
  }) async {
    try {
      return await _api.getAuditLogs(
        from: from,
        to: to,
        action: action,
        userId: userId,
        page: page,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<({List<int> bytes, String? contentDisposition})> exportSummary({
    required String format,
    required String from,
    required String to,
  }) async {
    try {
      return await _api.exportSummary(format: format, from: from, to: to);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<({List<int> bytes, String? contentDisposition})> exportProductsSold({
    required String format,
    required String from,
    required String to,
    required String sort,
  }) async {
    try {
      return await _api.exportProductsSold(
        format: format,
        from: from,
        to: to,
        sort: sort,
      );
    } catch (e) {
      _handleError(e);
    }
  }
}

final reportApiProvider = Provider<ReportApi>((ref) {
  return ReportApi(ref.watch(dioProvider));
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(reportApiProvider));
});
