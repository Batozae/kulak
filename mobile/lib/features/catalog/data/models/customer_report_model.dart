/// Baris laporan pelanggan dari GET /reports/customers.
class CustomerReportRowModel {
  final int customerId;
  final String name;
  final String phone;
  final int transactions;
  final int netSpend;
  final int avgBasket;
  final DateTime? lastPurchaseAt;

  const CustomerReportRowModel({
    required this.customerId,
    required this.name,
    required this.phone,
    required this.transactions,
    required this.netSpend,
    required this.avgBasket,
    this.lastPurchaseAt,
  });

  factory CustomerReportRowModel.fromJson(Map<String, dynamic> json) {
    return CustomerReportRowModel(
      customerId: (json['customer_id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      netSpend: (json['net_spend'] as num?)?.toInt() ?? 0,
      avgBasket: (json['avg_basket'] as num?)?.toInt() ?? 0,
      lastPurchaseAt: json['last_purchase_at'] != null
          ? DateTime.tryParse(json['last_purchase_at'] as String)
          : null,
    );
  }
}

/// Ringkasan laporan pelanggan pada meta.summary GET /reports/customers.
class CustomerReportSummaryModel {
  final int newCustomers;
  final double customerTransactionsPct;
  final int totalTransactions;
  final int customerTransactions;

  const CustomerReportSummaryModel({
    required this.newCustomers,
    required this.customerTransactionsPct,
    required this.totalTransactions,
    required this.customerTransactions,
  });

  factory CustomerReportSummaryModel.fromJson(Map<String, dynamic> json) {
    return CustomerReportSummaryModel(
      newCustomers: (json['new_customers'] as num?)?.toInt() ?? 0,
      customerTransactionsPct:
          (json['customer_transactions_pct'] as num?)?.toDouble() ?? 0.0,
      totalTransactions: (json['total_transactions'] as num?)?.toInt() ?? 0,
      customerTransactions:
          (json['customer_transactions'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Respons lengkap GET /reports/customers.
class CustomersReportModel {
  final List<CustomerReportRowModel> items;
  final CustomerReportSummaryModel summary;
  final String sort;
  final int limit;
  final String? from;
  final String? to;

  const CustomersReportModel({
    required this.items,
    required this.summary,
    required this.sort,
    required this.limit,
    this.from,
    this.to,
  });

  factory CustomersReportModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    final summaryJson = meta['summary'] as Map<String, dynamic>? ?? const {};
    return CustomersReportModel(
      items: raw
          .map(
            (e) => CustomerReportRowModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      summary: CustomerReportSummaryModel.fromJson(summaryJson),
      sort: meta['sort'] as String? ?? 'spend',
      limit: (meta['limit'] as num?)?.toInt() ?? 20,
      from: meta['from'] as String?,
      to: meta['to'] as String?,
    );
  }
}
