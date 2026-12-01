import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import 'employee_api.dart';
import 'models/employee_models.dart';

/// Repository konkret modul Pegawai/Kasir (modul ringkas, 05_FRONTEND §2).
class EmployeeRepository {
  final EmployeeApi _api;

  EmployeeRepository(this._api);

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

  Future<List<CashierModel>> getCashiers() async {
    try {
      return await _api.getCashiers();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CreateCashierResult> createCashier({
    required String name,
    required String username,
  }) async {
    try {
      return await _api.createCashier(name: name, username: username);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CashierModel> updateCashier(
    int id, {
    String? name,
    bool? isActive,
  }) async {
    try {
      return await _api.updateCashier(id, name: name, isActive: isActive);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<String> resetPin(int id) async {
    try {
      return await _api.resetPin(id);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CashierPaySettingModel?> getPaySetting(int id) async {
    try {
      return await _api.getPaySetting(id);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CashierPaySettingModel> updatePaySetting(
    int id, {
    required int hourlyRate,
    required double commissionPct,
    String? effectiveFrom,
  }) async {
    try {
      return await _api.updatePaySetting(
        id,
        hourlyRate: hourlyRate,
        commissionPct: commissionPct,
        effectiveFrom: effectiveFrom,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<AttendanceModel> clockIn({String? note}) async {
    try {
      return await _api.clockIn(note: note);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<AttendanceModel> clockOut() async {
    try {
      return await _api.clockOut();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<AttendancePageModel> getAttendances({
    String? from,
    String? to,
    int? userId,
    int page = 1,
  }) async {
    try {
      return await _api.getAttendances(
        from: from,
        to: to,
        userId: userId,
        page: page,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<List<AttendanceReportItemModel>> getAttendanceReport({
    String? from,
    String? to,
    int? userId,
  }) async {
    try {
      return await _api.getAttendanceReport(
        from: from,
        to: to,
        userId: userId,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CommissionsReportModel> getCommissionsReport({
    String? from,
    String? to,
    int? userId,
  }) async {
    try {
      return await _api.getCommissionsReport(
        from: from,
        to: to,
        userId: userId,
      );
    } catch (e) {
      _handleError(e);
    }
  }
}

final employeeApiProvider = Provider<EmployeeApi>((ref) {
  return EmployeeApi(ref.watch(dioProvider));
});

final employeeRepositoryProvider = Provider<EmployeeRepository>((ref) {
  return EmployeeRepository(ref.watch(employeeApiProvider));
});
