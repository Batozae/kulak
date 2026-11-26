/// Ringkasan supplier pada faktur pembelian.
class PurchaseInvoiceSupplier {
  final int id;
  final String name;

  const PurchaseInvoiceSupplier({
    required this.id,
    required this.name,
  });
}

/// Item baris pada faktur pembelian.
class PurchaseInvoiceItem {
  final int id;
  final int productId;
  final String productName;
  final String unit;
  final int qty;
  final int unitCost;
  final int subtotal;

  const PurchaseInvoiceItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.qty,
    required this.unitCost,
    required this.subtotal,
  });
}

/// Entitas faktur pembelian (02 §4 & PurchaseInvoiceResource).
class PurchaseInvoice {
  final int id;
  final PurchaseInvoiceSupplier? supplier;
  final String status;
  final String source;
  final String? referenceNo;
  final String invoiceDate;
  final DateTime? receivedAt;
  final int total;
  final int? itemsCount;
  final List<PurchaseInvoiceItem> items;
  final DateTime? createdAt;

  const PurchaseInvoice({
    required this.id,
    this.supplier,
    required this.status,
    required this.source,
    this.referenceNo,
    required this.invoiceDate,
    this.receivedAt,
    required this.total,
    this.itemsCount,
    this.items = const [],
    this.createdAt,
  });

  bool get isDraft => status == 'draft';
  bool get isReceived => status == 'received';
}
