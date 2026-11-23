import 'package:dio/dio.dart';

import 'models/cash_movement_model.dart';
import 'models/shift_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint shift dan kas (Dokumen 02 Bagian 4).
class ShiftApi {
  final Dio _dio;

  const ShiftApi(this._dio);

  /// POST /shifts/open
  Future<ShiftModel> openShift({required int openingCash}) async {
    final response = await _dio.post(
      '/shifts/open',
      data: {'opening_cash': openingCash},
    );
    final data = response.data as Map<String, dynamic>;
    return ShiftModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// GET /shifts/current
  Future<ShiftModel?> getCurrentShift() async {
    final response = await _dio.get('/shifts/current');
    final data = response.data as Map<String, dynamic>;
    if (data['data'] == null) {
      return null;
    }
    return ShiftModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// POST /shifts/current/close
  Future<ShiftModel> closeCurrentShift({
    required int countedCash,
    String? closeNote,
  }) async {
    final payload = <String, dynamic>{
      'counted_cash': countedCash,
      if (closeNote != null && closeNote.trim().isNotEmpty)
        'close_note': closeNote.trim(),
    };

    final response = await _dio.post('/shifts/current/close', data: payload);
    final data = response.data as Map<String, dynamic>;
    return ShiftModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// POST /shifts/{id}/force-close
  Future<ShiftModel> forceCloseShift(
    int id, {
    required String closeNote,
    int? countedCash,
  }) async {
    final payload = <String, dynamic>{
      'close_note': closeNote.trim(),
      'counted_cash': ?countedCash,
    };

    final response = await _dio.post('/shifts/$id/force-close', data: payload);
    final data = response.data as Map<String, dynamic>;
    return ShiftModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// POST /cash-movements
  Future<CashMovementModel> recordCashMovement({
    required String type,
    required int amount,
    required String reason,
  }) async {
    final response = await _dio.post(
      '/cash-movements',
      data: {'type': type, 'amount': amount, 'reason': reason.trim()},
    );
    final data = response.data as Map<String, dynamic>;
    return CashMovementModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// GET /shifts
  Future<({List<ShiftModel> items, int currentPage, int lastPage, int total})>
  getShifts({
    int? userId,
    String? status,
    String? from,
    String? to,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'user_id': ?userId,
      if (status != null && status.isNotEmpty) 'status': status,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };

    final response = await _dio.get('/shifts', queryParameters: queryParams);
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? [];
    final items = rawList
        .map((e) => ShiftModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? {};
    final currentPage = (meta['current_page'] as num?)?.toInt() ?? page;
    final lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
    final total = (meta['total'] as num?)?.toInt() ?? items.length;

    return (
      items: items,
      currentPage: currentPage,
      lastPage: lastPage,
      total: total,
    );
  }

  /// GET /shifts/{id}
  Future<ShiftModel> getShiftDetail(int id) async {
    final response = await _dio.get('/shifts/$id');
    final data = response.data as Map<String, dynamic>;
    return ShiftModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// GET /shifts/{id}/cash
  Future<List<CashMovementModel>> getCashMovements(int shiftId) async {
    final response = await _dio.get('/shifts/$shiftId/cash');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? [];
    return rawList
        .map((e) => CashMovementModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
