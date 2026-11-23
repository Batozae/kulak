/// Entitas ringkasan mutasi kas pada shift aktif (Dokumen 02 Bagian 4).
class ShiftSummaryEntity {
  final int openingCash;
  final int cashSales;
  final int cashIn;
  final int cashOut;
  final int refund;

  const ShiftSummaryEntity({
    required this.openingCash,
    required this.cashSales,
    required this.cashIn,
    required this.cashOut,
    required this.refund,
  });

  /// Total saldo kas yang diharapkan saat ini (opening + sales + in - out - refund)
  int get expectedTotal => openingCash + cashSales + cashIn - cashOut - refund;
}
