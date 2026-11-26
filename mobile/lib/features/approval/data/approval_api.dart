import 'package:dio/dio.dart';

import 'models/approval_request_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint return-requests dan approvals (02 §4).
class ApprovalApi {
  final Dio _dio;

  const ApprovalApi(this._dio);

  Future<ApprovalRequestModel> submitReturnRequest({
    required int saleId,
    required String type,
    required String reason,
    List<({int saleItemId, int qty})>? items,
  }) async {
    final payload = <String, dynamic>{
      'type': type,
      'reason': reason.trim(),
      if (items != null && items.isNotEmpty)
        'items': items
            .map((it) => {'sale_item_id': it.saleItemId, 'qty': it.qty})
            .toList(),
    };

    final response = await _dio.post(
      '/sales/$saleId/return-requests',
      data: payload,
    );
    final body = response.data as Map<String, dynamic>;
    return ApprovalRequestModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<
    ({
      List<ApprovalRequestModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getApprovals({
    String? status,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      if (status != null && status.isNotEmpty) 'status': status,
    };

    final response = await _dio.get('/approvals', queryParameters: queryParams);
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => ApprovalRequestModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<ApprovalRequestModel> approve(int id, {String? note}) async {
    final trimmed = note?.trim();
    final response = await _dio.post(
      '/approvals/$id/approve',
      data: {
        'note': (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
      },
    );
    final body = response.data as Map<String, dynamic>;
    return ApprovalRequestModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<ApprovalRequestModel> reject(int id, {required String note}) async {
    final response = await _dio.post(
      '/approvals/$id/reject',
      data: {'note': note.trim()},
    );
    final body = response.data as Map<String, dynamic>;
    return ApprovalRequestModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
