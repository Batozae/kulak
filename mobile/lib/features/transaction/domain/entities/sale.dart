import 'customer.dart';

/// Entitas item transaksi (tanpa cost_snapshot agar aman untuk kasir).
class SaleItem {
  final int id;
  final int productId;
  final String nameSnapshot;
  final int qty;
  final int price;
  final int discount;
  final int? promoId;

  const SaleItem({
    required this.id,
    required this.productId,
    required this.nameSnapshot,
    required this.qty,
    required this.price,
    required this.discount,
    this.promoId,
  });
}

/// Entitas pembayaran transaksi.
class SalePayment {
  final int id;
  final String method;
  final int amount;
  final String? reference;

  const SalePayment({
    required this.id,
    required this.method,
    required this.amount,
    this.reference,
  });
}

/// Ringkasan pengajuan void/refund pada transaksi (baca saja).
class SaleReturnRequest {
  final String type;
  final String status;
  final String? reason;
  final String? note;

  const SaleReturnRequest({
    required this.type,
    required this.status,
    this.reason,
    this.note,
  });
}

/// Ringkasan retur yang telah disetujui pada transaksi (baca saja).
class SaleReturnSummary {
  final String type;
  final int refundAmount;
  final String refundMethod;

  const SaleReturnSummary({
    required this.type,
    required this.refundAmount,
    required this.refundMethod,
  });
}

/// Entitas transaksi penjualan.
/// [costTotal] hanya terisi untuk pemilik dari respons server; kasir selalu null.
class Sale {
  final int id;
  final String? invoiceNo;
  final String status;
  final int subtotal;
  final int discountTotal;
  final int total;
  final int paidTotal;
  final int changeAmount;
  final DateTime? completedAt;
  final String? idempotencyKey;
  final Customer? customer;
  final int? promoId;
  final List<SaleItem> items;
  final List<SalePayment> payments;
  final SaleReturnRequest? returnRequest;
  final List<SaleReturnSummary> returns;
  final int? costTotal;
  final DateTime? createdAt;

  const Sale({
    required this.id,
    this.invoiceNo,
    required this.status,
    required this.subtotal,
    required this.discountTotal,
    required this.total,
    required this.paidTotal,
    required this.changeAmount,
    this.completedAt,
    this.idempotencyKey,
    this.customer,
    this.promoId,
    this.items = const [],
    this.payments = const [],
    this.returnRequest,
    this.returns = const [],
    this.costTotal,
    this.createdAt,
  });
}
