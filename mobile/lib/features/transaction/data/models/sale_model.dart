import '../../domain/entities/sale.dart';
import 'customer_model.dart';

class SaleItemModel extends SaleItem {
  const SaleItemModel({
    required super.id,
    required super.productId,
    required super.nameSnapshot,
    required super.qty,
    required super.price,
    required super.discount,
    super.promoId,
  });

  factory SaleItemModel.fromJson(Map<String, dynamic> json) {
    return SaleItemModel(
      id: (json['id'] as num).toInt(),
      productId: (json['product_id'] as num).toInt(),
      nameSnapshot: json['name_snapshot'] as String? ?? '',
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      discount: (json['discount'] as num?)?.toInt() ?? 0,
      promoId: (json['promo_id'] as num?)?.toInt(),
    );
  }
}

class SalePaymentModel extends SalePayment {
  const SalePaymentModel({
    required super.id,
    required super.method,
    required super.amount,
    super.reference,
  });

  factory SalePaymentModel.fromJson(Map<String, dynamic> json) {
    return SalePaymentModel(
      id: (json['id'] as num).toInt(),
      method: json['method'] as String? ?? 'cash',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      reference: json['reference'] as String?,
    );
  }
}

class SaleReturnRequestModel extends SaleReturnRequest {
  const SaleReturnRequestModel({
    required super.type,
    required super.status,
    super.reason,
    super.note,
  });

  factory SaleReturnRequestModel.fromJson(Map<String, dynamic> json) {
    return SaleReturnRequestModel(
      type: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      reason: json['reason'] as String?,
      note: json['note'] as String?,
    );
  }
}

class SaleReturnSummaryModel extends SaleReturnSummary {
  const SaleReturnSummaryModel({
    required super.type,
    required super.refundAmount,
    required super.refundMethod,
  });

  factory SaleReturnSummaryModel.fromJson(Map<String, dynamic> json) {
    return SaleReturnSummaryModel(
      type: json['type'] as String? ?? '',
      refundAmount: (json['refund_amount'] as num?)?.toInt() ?? 0,
      refundMethod: json['refund_method'] as String? ?? 'cash',
    );
  }
}

/// DTO transaksi sesuai SaleResource.
class SaleModel extends Sale {
  const SaleModel({
    required super.id,
    super.invoiceNo,
    required super.status,
    required super.subtotal,
    required super.discountTotal,
    required super.total,
    required super.paidTotal,
    required super.changeAmount,
    super.completedAt,
    super.idempotencyKey,
    super.customer,
    super.promoId,
    super.items,
    super.payments,
    super.returnRequest,
    super.returns,
    super.costTotal,
    super.createdAt,
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    final customerJson = json['customer'] as Map<String, dynamic>?;
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final rawPayments = json['payments'] as List<dynamic>? ?? const [];
    final returnReqJson = json['return_request'] as Map<String, dynamic>?;
    final rawReturns = json['returns'] as List<dynamic>? ?? const [];

    return SaleModel(
      id: (json['id'] as num).toInt(),
      invoiceNo: json['invoice_no'] as String?,
      status: json['status'] as String? ?? 'pending',
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      discountTotal: (json['discount_total'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      paidTotal: (json['paid_total'] as num?)?.toInt() ?? 0,
      changeAmount: (json['change_amount'] as num?)?.toInt() ?? 0,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      idempotencyKey: json['idempotency_key'] as String?,
      customer: customerJson != null
          ? CustomerModel.fromJson(customerJson)
          : null,
      promoId: (json['promo_id'] as num?)?.toInt(),
      items: rawItems
          .map((e) => SaleItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      payments: rawPayments
          .map((e) => SalePaymentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      returnRequest: returnReqJson != null
          ? SaleReturnRequestModel.fromJson(returnReqJson)
          : null,
      returns: rawReturns
          .map(
            (e) => SaleReturnSummaryModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      costTotal: (json['cost_total'] as num?)?.toInt(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
