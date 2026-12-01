import 'package:dio/dio.dart';

import 'models/report_models.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint /reports/* dan /audit-logs (02 §4).
class ReportApi {
  final Dio _dio;

  const ReportApi(this._dio);

  Future<ReportSummaryModel> getSummary({
    required String from,
    required String to,
  }) async {
    final res = await _dio.get(
      '/reports/summary',
      queryParameters: {'from': from, 'to': to},
    );
    final body = res.data as Map<String, dynamic>;
    return ReportSummaryModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<ReportComparisonModel> getComparison({
    required String from,
    required String to,
  }) async {
    final res = await _dio.get(
      '/reports/comparison',
      queryParameters: {'from': from, 'to': to},
    );
    final body = res.data as Map<String, dynamic>;
    return ReportComparisonModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<TrendPointModel>> getTrend({
    required String from,
    required String to,
    String granularity = 'day',
  }) async {
    final res = await _dio.get(
      '/reports/trend',
      queryParameters: {'from': from, 'to': to, 'granularity': granularity},
    );
    final body = res.data as Map<String, dynamic>;
    final raw = body['data'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => TrendPointModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ByCategoryReportModel> getByCategory({
    required String from,
    required String to,
  }) async {
    final res = await _dio.get(
      '/reports/by-category',
      queryParameters: {'from': from, 'to': to},
    );
    return ByCategoryReportModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<ProductSoldModel>> getProductsSold({
    required String from,
    required String to,
    String sort = 'qty',
    int limit = 30,
  }) async {
    final res = await _dio.get(
      '/reports/products-sold',
      queryParameters: {'from': from, 'to': to, 'sort': sort, 'limit': limit},
    );
    final body = res.data as Map<String, dynamic>;
    final raw = body['data'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => ProductSoldModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<DiscountsReportModel> getDiscounts({
    required String from,
    required String to,
  }) async {
    final res = await _dio.get(
      '/reports/discounts',
      queryParameters: {'from': from, 'to': to},
    );
    final body = res.data as Map<String, dynamic>;
    return DiscountsReportModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<VoidsReportModel> getVoids({
    required String from,
    required String to,
    int page = 1,
  }) async {
    final res = await _dio.get(
      '/reports/voids',
      queryParameters: {'from': from, 'to': to, 'page': page},
    );
    return VoidsReportModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<CashReportModel> getCash({
    required String from,
    required String to,
  }) async {
    final res = await _dio.get(
      '/reports/cash',
      queryParameters: {'from': from, 'to': to},
    );
    return CashReportModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<AuditLogPageModel> getAuditLogs({
    required String from,
    required String to,
    String? action,
    int? userId,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'from': from,
      'to': to,
      'page': page,
      if (action != null && action.isNotEmpty) 'action': action,
      'user_id': ?userId,
    };
    final res = await _dio.get('/audit-logs', queryParameters: queryParams);
    return AuditLogPageModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<({List<int> bytes, String? contentDisposition})> exportSummary({
    required String format,
    required String from,
    required String to,
  }) async {
    final res = await _dio.get<List<int>>(
      '/reports/summary/export',
      queryParameters: {'format': format, 'from': from, 'to': to},
      options: Options(responseType: ResponseType.bytes),
    );
    return (
      bytes: res.data ?? const <int>[],
      contentDisposition: res.headers.value('content-disposition'),
    );
  }

  Future<({List<int> bytes, String? contentDisposition})> exportProductsSold({
    required String format,
    required String from,
    required String to,
    required String sort,
  }) async {
    final res = await _dio.get<List<int>>(
      '/reports/products-sold/export',
      queryParameters: {
        'format': format,
        'from': from,
        'to': to,
        'sort': sort,
      },
      options: Options(responseType: ResponseType.bytes),
    );
    return (
      bytes: res.data ?? const <int>[],
      contentDisposition: res.headers.value('content-disposition'),
    );
  }
}
