import 'shift_summary_entity.dart';

/// Entitas data sesi Shift kerja kasir (Dokumen 02 Bagian 2, 4, 5).
class ShiftEntity {
  final int id;
  final int businessId;
  final int userId;
  final DateTime? openedAt;
  final DateTime? closedAt;
  final int openingCash;
  final int? expectedCash;
  final int? countedCash;
  final int? difference;
  final String status; // 'open', 'closed', 'force_closed'
  final int? closedBy;
  final String? closeNote;
  final ShiftSummaryEntity? summary;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ShiftEntity({
    required this.id,
    required this.businessId,
    required this.userId,
    this.openedAt,
    this.closedAt,
    required this.openingCash,
    this.expectedCash,
    this.countedCash,
    this.difference,
    required this.status,
    this.closedBy,
    this.closeNote,
    this.summary,
    this.createdAt,
    this.updatedAt,
  });

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';
  bool get isForceClosed => status == 'force_closed';
  bool get isEnded => isClosed || isForceClosed;
  bool get hasDifference => difference != null && difference != 0;

  String get statusLabel {
    switch (status) {
      case 'open':
        return 'Aktif';
      case 'closed':
        return 'Ditutup';
      case 'force_closed':
        return 'Ditutup Paksa';
      default:
        return status;
    }
  }
}
