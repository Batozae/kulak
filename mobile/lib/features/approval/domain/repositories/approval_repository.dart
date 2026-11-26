import '../entities/approval_request.dart';

/// Kontrak repository modul persetujuan void/refund (Dokumen 05 Bagian 2).
abstract class ApprovalRepository {
  Future<ApprovalRequest> submitReturnRequest({
    required int saleId,
    required String type,
    required String reason,
    List<({int saleItemId, int qty})>? items,
  });

  Future<
    ({
      List<ApprovalRequest> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getApprovals({
    String? status,
    int page = 1,
  });

  Future<ApprovalRequest> approve(int id, {String? note});

  Future<ApprovalRequest> reject(int id, {required String note});
}
