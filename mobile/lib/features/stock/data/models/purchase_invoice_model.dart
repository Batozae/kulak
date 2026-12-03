import '../../domain/entities/purchase_invoice.dart';

class PurchaseInvoiceSupplierModel extends PurchaseInvoiceSupplier {
  const PurchaseInvoiceSupplierModel({required super.id, required super.name});

  factory PurchaseInvoiceSupplierModel.fromJson(Map<String, dynamic> json) {
    return PurchaseInvoiceSupplierModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

class PurchaseInvoiceItemModel extends PurchaseInvoiceItem {
  const PurchaseInvoiceItemModel({
    required super.id,
    required super.productId,
    required super.productName,
    required super.unit,
    required super.qty,
    required super.unitCost,
    required super.subtotal,
  });

  factory PurchaseInvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['qty'] as num?)?.toInt() ?? 0;
    final unitCost = (json['unit_cost'] as num?)?.toInt() ?? 0;
    return PurchaseInvoiceItemModel(
      id: (json['id'] as num).toInt(),
      productId: (json['product_id'] as num).toInt(),
      productName: json['product_name'] as String? ?? '',
      unit: json['unit'] as String? ?? 'pcs',
      qty: qty,
      unitCost: unitCost,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? (qty * unitCost),
    );
  }
}

/// DTO faktur pembelian sesuai PurchaseInvoiceResource.
class PurchaseInvoiceModel extends PurchaseInvoice {
  const PurchaseInvoiceModel({
    required super.id,
    super.supplier,
    required super.status,
    required super.source,
    super.referenceNo,
    required super.invoiceDate,
    super.receivedAt,
    required super.total,
    super.itemsCount,
    super.items,
    super.createdAt,
  });

  factory PurchaseInvoiceModel.fromJson(Map<String, dynamic> json) {
    final supplierJson = json['supplier'] as Map<String, dynamic>?;
    final rawItems = json['items'] as List<dynamic>?;

    return PurchaseInvoiceModel(
      id: (json['id'] as num).toInt(),
      supplier: supplierJson != null
          ? PurchaseInvoiceSupplierModel.fromJson(supplierJson)
          : null,
      status: json['status'] as String? ?? 'draft',
      source: json['source'] as String? ?? 'manual',
      referenceNo: json['reference_no'] as String?,
      invoiceDate: json['invoice_date'] as String? ?? '',
      receivedAt: json['received_at'] != null
          ? DateTime.tryParse(json['received_at'] as String)
          : null,
      total: (json['total'] as num?)?.toInt() ?? 0,
      itemsCount: (json['items_count'] as num?)?.toInt(),
      items: rawItems == null
          ? const []
          : rawItems
                .map(
                  (e) => PurchaseInvoiceItemModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
