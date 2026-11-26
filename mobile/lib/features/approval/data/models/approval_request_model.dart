import '../../domain/entities/approval_request.dart';

class ApprovalItemModel extends ApprovalItem {
  const ApprovalItemModel({
    required super.name,
    required super.qty,
    required super.amount,
  });

  factory ApprovalItemModel.fromJson(Map<String, dynamic> json) {
    return ApprovalItemModel(
      name: json['name'] as String? ?? '-',
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// DTO pengajuan persetujuan sesuai ApprovalResource.
class ApprovalRequestModel extends ApprovalRequest {
  const ApprovalRequestModel({
    required super.id,
    required super.type,
    required super.status,
    super.reason,
    super.requestedByName,
    required super.saleId,
    super.invoiceNo,
    super.items,
    super.refundAmount,
    super.refundMethod,
    super.note,
    super.decidedByName,
    super.decidedAt,
  });

  factory ApprovalRequestModel.fromJson(Map<String, dynamic> json) {
    final requestedBy = json['requested_by'] as Map<String, dynamic>?;
    final decidedBy = json['decided_by'] as Map<String, dynamic>?;
    final rawItems = json['items'] as List<dynamic>? ?? const [];

    return ApprovalRequestModel(
      id: (json['id'] as num).toInt(),
      type: json['type'] as String? ?? 'void',
      status: json['status'] as String? ?? 'pending',
      reason: json['reason'] as String?,
      requestedByName: requestedBy?['name'] as String?,
      saleId: (json['sale_id'] as num?)?.toInt() ?? 0,
      invoiceNo: json['invoice_no'] as String?,
      items: rawItems
          .map((e) => ApprovalItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      refundAmount: (json['refund_amount'] as num?)?.toInt() ?? 0,
      refundMethod: json['refund_method'] as String?,
      note: json['note'] as String?,
      decidedByName: decidedBy?['name'] as String?,
      decidedAt: json['decided_at'] != null
          ? DateTime.tryParse(json['decided_at'] as String)
          : null,
    );
  }
}
