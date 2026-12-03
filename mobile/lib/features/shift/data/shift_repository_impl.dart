import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/cash_movement_entity.dart';
import '../domain/entities/shift_entity.dart';
import '../domain/repositories/shift_repository.dart';
import 'shift_api.dart';

/// Implementasi ShiftRepository yang memanggil ShiftApi dan menangani pemetaan galat ke ApiException.
class ShiftRepositoryImpl implements ShiftRepository {
  final ShiftApi _api;

  ShiftRepositoryImpl(this._api);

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
  Future<ShiftEntity> openShift({required int openingCash}) async {
    try {
      return await _api.openShift(openingCash: openingCash);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ShiftEntity?> getCurrentShift() async {
    try {
      return await _api.getCurrentShift();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ShiftEntity> closeCurrentShift({
    required int countedCash,
    String? closeNote,
  }) async {
    try {
      return await _api.closeCurrentShift(
        countedCash: countedCash,
        closeNote: closeNote,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ShiftEntity> forceCloseShift(
    int id, {
    required String closeNote,
    int? countedCash,
  }) async {
    try {
      return await _api.forceCloseShift(
        id,
        closeNote: closeNote,
        countedCash: countedCash,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<CashMovementEntity> recordCashMovement({
    required String type,
    required int amount,
    required String reason,
  }) async {
    try {
      return await _api.recordCashMovement(
        type: type,
        amount: amount,
        reason: reason,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({List<ShiftEntity> items, int currentPage, int lastPage, int total})>
  getShifts({
    int? userId,
    String? status,
    String? from,
    String? to,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final result = await _api.getShifts(
        userId: userId,
        status: status,
        from: from,
        to: to,
        page: page,
        perPage: perPage,
      );
      return (
        items: result.items,
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        total: result.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ShiftEntity> getShiftDetail(int id) async {
    try {
      return await _api.getShiftDetail(id);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<List<CashMovementEntity>> getCashMovements(int shiftId) async {
    try {
      return await _api.getCashMovements(shiftId);
    } catch (e) {
      _handleError(e);
    }
  }
}

final shiftApiProvider = Provider<ShiftApi>((ref) {
  final dio = ref.watch(dioProvider);
  return ShiftApi(dio);
});

final shiftRepositoryProvider = Provider<ShiftRepository>((ref) {
  final api = ref.watch(shiftApiProvider);
  return ShiftRepositoryImpl(api);
});
