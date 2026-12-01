import 'package:dio/dio.dart';

import 'models/employee_models.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint /cashiers/* (02 §4).
class EmployeeApi {
  final Dio _dio;

  const EmployeeApi(this._dio);

  Future<List<CashierModel>> getCashiers() async {
    final res = await _dio.get('/cashiers');
    final body = res.data as Map<String, dynamic>;
    final raw = body['data'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => CashierModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CreateCashierResult> createCashier({
    required String name,
    required String username,
  }) async {
    final res = await _dio.post(
      '/cashiers',
      data: {'name': name.trim(), 'username': username.trim()},
    );
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    return CreateCashierResult(
      cashier: CashierModel.fromJson(data),
      tempPin: data['temp_pin'] as String? ?? '',
    );
  }

  Future<CashierModel> updateCashier(
    int id, {
    String? name,
    bool? isActive,
  }) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      'is_active': ?isActive,
    };
    final res = await _dio.put('/cashiers/$id', data: payload);
    final body = res.data as Map<String, dynamic>;
    return CashierModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<String> resetPin(int id) async {
    final res = await _dio.post('/cashiers/$id/reset-pin');
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    return data['temp_pin'] as String? ?? '';
  }

  Future<CashierPaySettingModel?> getPaySetting(int id) async {
    final res = await _dio.get('/cashiers/$id/pay-setting');
    final body = res.data as Map<String, dynamic>;
    final data = body['data'];
    if (data == null) return null;
    return CashierPaySettingModel.fromJson(data as Map<String, dynamic>);
  }

  Future<CashierPaySettingModel> updatePaySetting(
    int id, {
    required int hourlyRate,
    required double commissionPct,
    String? effectiveFrom,
  }) async {
    final res = await _dio.put(
      '/cashiers/$id/pay-setting',
      data: {
        'hourly_rate': hourlyRate,
        'commission_pct': commissionPct,
        if (effectiveFrom != null && effectiveFrom.isNotEmpty)
          'effective_from': effectiveFrom,
      },
    );
    final body = res.data as Map<String, dynamic>;
    return CashierPaySettingModel.fromJson(
      body['data'] as Map<String, dynamic>,
    );
  }

  Future<AttendanceModel> clockIn({String? note}) async {
    final res = await _dio.post(
      '/attendance/clock-in',
      data: {if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
    );
    final body = res.data as Map<String, dynamic>;
    return AttendanceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<AttendanceModel> clockOut() async {
    final res = await _dio.post('/attendance/clock-out');
    final body = res.data as Map<String, dynamic>;
    return AttendanceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Map<String, dynamic> _buildAttendanceQuery({
    String? from,
    String? to,
    int? userId,
    int? page,
  }) {
    final query = <String, dynamic>{};
    if (page != null) query['page'] = page;
    if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
    if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();
    if (userId != null) query['user_id'] = userId;
    return query;
  }

  Future<AttendancePageModel> getAttendances({
    String? from,
    String? to,
    int? userId,
    int page = 1,
  }) async {
    final res = await _dio.get(
      '/attendance',
      queryParameters: _buildAttendanceQuery(
        from: from,
        to: to,
        userId: userId,
        page: page,
      ),
    );
    return AttendancePageModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<AttendanceReportItemModel>> getAttendanceReport({
    String? from,
    String? to,
    int? userId,
  }) async {
    final res = await _dio.get(
      '/reports/attendance',
      queryParameters: _buildAttendanceQuery(
        from: from,
        to: to,
        userId: userId,
      ),
    );
    final body = res.data as Map<String, dynamic>;
    final raw = body['data'] as List<dynamic>? ?? const [];
    return raw
        .map(
          (e) => AttendanceReportItemModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  Future<CommissionsReportModel> getCommissionsReport({
    String? from,
    String? to,
    int? userId,
  }) async {
    final res = await _dio.get(
      '/reports/commissions',
      queryParameters: _buildAttendanceQuery(
        from: from,
        to: to,
        userId: userId,
      ),
    );
    return CommissionsReportModel.fromJson(res.data as Map<String, dynamic>);
  }
}
