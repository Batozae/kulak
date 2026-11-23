/// Entitas pergerakan/mutasi kas shift (Dokumen 02 Bagian 2 & 4).
class CashMovementEntity {
  final int id;
  final int businessId;
  final int shiftId;
  final String type; // 'in', 'out', 'refund', 'sale'
  final int amount;
  final String? reason;
  final String? refType;
  final int? refId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CashMovementEntity({
    required this.id,
    required this.businessId,
    required this.shiftId,
    required this.type,
    required this.amount,
    this.reason,
    this.refType,
    this.refId,
    this.createdAt,
    this.updatedAt,
  });

  bool get isIn => type == 'in';
  bool get isOut => type == 'out';
  bool get isSale => type == 'sale';
  bool get isRefund => type == 'refund';

  /// Label jenis mutasi dalam Bahasa Indonesia
  String get typeLabel {
    switch (type) {
      case 'in':
        return 'Kas Masuk';
      case 'out':
        return 'Kas Keluar';
      case 'sale':
        return 'Penjualan Tunai';
      case 'refund':
        return 'Pengembalian Tunai';
      default:
        return type;
    }
  }
}
