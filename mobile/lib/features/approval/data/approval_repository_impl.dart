import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/approval_request.dart';
import '../domain/repositories/approval_repository.dart';
import 'approval_api.dart';

/// Implementasi ApprovalRepository yang memetakan galat Dio ke ApiException.
class ApprovalRepositoryImpl implements ApprovalRepository {
  final ApprovalApi _api;

  ApprovalRepositoryImpl(this._api);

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
  Future<ApprovalRequest> submitReturnRequest({
    required int saleId,
    required String type,
    required String reason,
    List<({int saleItemId, int qty})>? items,
  }) async {
    try {
      return await _api.submitReturnRequest(
        saleId: saleId,
        type: type,
        reason: reason,
        items: items,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<
    ({
      List<ApprovalRequest> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getApprovals({String? status, int page = 1}) async {
    try {
      final res = await _api.getApprovals(status: status, page: page);
      return (
        items: res.items.cast<ApprovalRequest>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ApprovalRequest> approve(int id, {String? note}) async {
    try {
      return await _api.approve(id, note: note);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<ApprovalRequest> reject(int id, {required String note}) async {
    try {
      return await _api.reject(id, note: note);
    } catch (e) {
      _handleError(e);
    }
  }
}

final approvalApiProvider = Provider<ApprovalApi>((ref) {
  return ApprovalApi(ref.watch(dioProvider));
});

final approvalRepositoryProvider = Provider<ApprovalRepository>((ref) {
  return ApprovalRepositoryImpl(ref.watch(approvalApiProvider));
});
