/// Item yang diajukan untuk retur/refund pada sebuah pengajuan persetujuan.
class ApprovalItem {
  final String name;
  final int qty;
  final int amount;

  const ApprovalItem({
    required this.name,
    required this.qty,
    required this.amount,
  });
}

/// Entitas pengajuan persetujuan void/refund (02 §4 & ApprovalResource).
class ApprovalRequest {
  final int id;
  final String type;
  final String status;
  final String? reason;
  final String? requestedByName;
  final int saleId;
  final String? invoiceNo;
  final List<ApprovalItem> items;
  final int refundAmount;
  final String? refundMethod;
  final String? note;
  final String? decidedByName;
  final DateTime? decidedAt;

  const ApprovalRequest({
    required this.id,
    required this.type,
    required this.status,
    this.reason,
    this.requestedByName,
    required this.saleId,
    this.invoiceNo,
    this.items = const [],
    this.refundAmount = 0,
    this.refundMethod,
    this.note,
    this.decidedByName,
    this.decidedAt,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isVoid => type == 'void';
  bool get isRefund => type == 'refund';
}
