/// Model ringkasan laporan penjualan (ReportService::getSummary + ReportMetrics).
class ReportSummaryModel {
  final int grossSales;
  final int refundsTotal;
  final int netSales;
  final int cogs;
  final int grossProfit;
  final double? marginPct;
  final int transactions;
  final int voidedCount;
  final int avgBasket;
  final int itemsSold;
  final int discountTotal;
  final int cashMethodAmount;
  final int qrisMethodAmount;

  const ReportSummaryModel({
    required this.grossSales,
    required this.refundsTotal,
    required this.netSales,
    required this.cogs,
    required this.grossProfit,
    this.marginPct,
    required this.transactions,
    required this.voidedCount,
    required this.avgBasket,
    required this.itemsSold,
    required this.discountTotal,
    required this.cashMethodAmount,
    required this.qrisMethodAmount,
  });

  factory ReportSummaryModel.fromJson(Map<String, dynamic> json) {
    final byMethod = json['by_method'] as Map<String, dynamic>? ?? const {};
    return ReportSummaryModel(
      grossSales: (json['gross_sales'] as num?)?.toInt() ?? 0,
      refundsTotal: (json['refunds_total'] as num?)?.toInt() ?? 0,
      netSales: (json['net_sales'] as num?)?.toInt() ?? 0,
      cogs: (json['cogs'] as num?)?.toInt() ?? 0,
      grossProfit: (json['gross_profit'] as num?)?.toInt() ?? 0,
      marginPct: (json['margin_pct'] as num?)?.toDouble(),
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      voidedCount: (json['voided_count'] as num?)?.toInt() ?? 0,
      avgBasket: (json['avg_basket'] as num?)?.toInt() ?? 0,
      itemsSold: (json['items_sold'] as num?)?.toInt() ?? 0,
      discountTotal: (json['discount_total'] as num?)?.toInt() ?? 0,
      cashMethodAmount: (byMethod['cash'] as num?)?.toInt() ?? 0,
      qrisMethodAmount: (byMethod['qris'] as num?)?.toInt() ?? 0,
    );
  }
}

class ComparisonDeltaModel {
  final String field;
  final int abs;
  final double? pct;

  const ComparisonDeltaModel({
    required this.field,
    required this.abs,
    this.pct,
  });

  factory ComparisonDeltaModel.fromJson(Map<String, dynamic> json) {
    return ComparisonDeltaModel(
      field: json['field'] as String? ?? '',
      abs: (json['abs'] as num?)?.toInt() ?? 0,
      pct: (json['pct'] as num?)?.toDouble(),
    );
  }
}

class ReportComparisonModel {
  final List<ComparisonDeltaModel> deltas;

  const ReportComparisonModel({this.deltas = const []});

  ComparisonDeltaModel? deltaFor(String field) {
    for (final d in deltas) {
      if (d.field == field) return d;
    }
    return null;
  }

  factory ReportComparisonModel.fromJson(Map<String, dynamic> json) {
    final rawDelta = json['delta'] as List<dynamic>? ?? const [];
    return ReportComparisonModel(
      deltas: rawDelta
          .map((e) => ComparisonDeltaModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TrendPointModel {
  final String bucket;
  final int netSales;
  final int grossProfit;
  final int transactions;
  final String? startDate;
  final String? endDate;

  const TrendPointModel({
    required this.bucket,
    required this.netSales,
    required this.grossProfit,
    required this.transactions,
    this.startDate,
    this.endDate,
  });

  factory TrendPointModel.fromJson(Map<String, dynamic> json) {
    return TrendPointModel(
      bucket: json['bucket'] as String? ?? '',
      netSales: (json['net_sales'] as num?)?.toInt() ?? 0,
      grossProfit: (json['gross_profit'] as num?)?.toInt() ?? 0,
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
    );
  }
}

class CategoryReportItemModel {
  final int categoryId;
  final String categoryName;
  final int qty;
  final int netSales;
  final int grossProfit;

  const CategoryReportItemModel({
    required this.categoryId,
    required this.categoryName,
    required this.qty,
    required this.netSales,
    required this.grossProfit,
  });

  factory CategoryReportItemModel.fromJson(Map<String, dynamic> json) {
    return CategoryReportItemModel(
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      categoryName: json['category_name'] as String? ?? '-',
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      netSales: (json['net_sales'] as num?)?.toInt() ?? 0,
      grossProfit: (json['gross_profit'] as num?)?.toInt() ?? 0,
    );
  }
}

class ByCategoryReportModel {
  final List<CategoryReportItemModel> items;
  final String? note;

  const ByCategoryReportModel({this.items = const [], this.note});

  factory ByCategoryReportModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return ByCategoryReportModel(
      items: raw
          .map(
            (e) => CategoryReportItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      note: meta['note'] as String?,
    );
  }
}

class ProductSoldModel {
  final int productId;
  final String name;
  final String? barcode;
  final int qty;
  final int revenue;
  final int grossProfit;

  const ProductSoldModel({
    required this.productId,
    required this.name,
    this.barcode,
    required this.qty,
    required this.revenue,
    required this.grossProfit,
  });

  factory ProductSoldModel.fromJson(Map<String, dynamic> json) {
    return ProductSoldModel(
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '-',
      barcode: json['barcode'] as String?,
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toInt() ?? 0,
      grossProfit: (json['gross_profit'] as num?)?.toInt() ?? 0,
    );
  }
}

class PromoDiscountItemModel {
  final int? promoId;
  final String name;
  final int transactions;
  final int discountAmount;

  const PromoDiscountItemModel({
    this.promoId,
    required this.name,
    required this.transactions,
    required this.discountAmount,
  });

  factory PromoDiscountItemModel.fromJson(Map<String, dynamic> json) {
    return PromoDiscountItemModel(
      promoId: (json['promo_id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '-',
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      discountAmount: (json['discount_amount'] as num?)?.toInt() ?? 0,
    );
  }
}

class DiscountsReportModel {
  final int totalDiscount;
  final int discountedTransactions;
  final List<PromoDiscountItemModel> promos;

  const DiscountsReportModel({
    required this.totalDiscount,
    required this.discountedTransactions,
    this.promos = const [],
  });

  factory DiscountsReportModel.fromJson(Map<String, dynamic> json) {
    final rawPromos = json['promos'] as List<dynamic>? ?? const [];
    return DiscountsReportModel(
      totalDiscount: (json['total_discount'] as num?)?.toInt() ?? 0,
      discountedTransactions:
          (json['discounted_transactions'] as num?)?.toInt() ?? 0,
      promos: rawPromos
          .map(
            (e) => PromoDiscountItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class VoidReportItemModel {
  final int id;
  final String? invoiceNo;
  final String type;
  final String? reason;
  final int refundAmount;
  final String? refundMethod;
  final String? cashierName;
  final String? decidedByName;
  final DateTime? createdAt;

  const VoidReportItemModel({
    required this.id,
    this.invoiceNo,
    required this.type,
    this.reason,
    required this.refundAmount,
    this.refundMethod,
    this.cashierName,
    this.decidedByName,
    this.createdAt,
  });

  factory VoidReportItemModel.fromJson(Map<String, dynamic> json) {
    return VoidReportItemModel(
      id: (json['id'] as num).toInt(),
      invoiceNo: json['invoice_no'] as String?,
      type: json['type'] as String? ?? 'void',
      reason: json['reason'] as String?,
      refundAmount: (json['refund_amount'] as num?)?.toInt() ?? 0,
      refundMethod: json['refund_method'] as String?,
      cashierName: json['cashier_name'] as String?,
      decidedByName: json['decided_by_name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

class VoidsReportModel {
  final List<VoidReportItemModel> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final int totalCount;
  final int totalAmount;
  final int rejectedCount;

  const VoidsReportModel({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.totalCount = 0,
    this.totalAmount = 0,
    this.rejectedCount = 0,
  });

  bool get hasMore => currentPage < lastPage;

  factory VoidsReportModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    final summary = meta['summary'] as Map<String, dynamic>? ?? const {};
    return VoidsReportModel(
      items: raw
          .map((e) => VoidReportItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? raw.length,
      totalCount: (summary['total_count'] as num?)?.toInt() ?? 0,
      totalAmount: (summary['total_amount'] as num?)?.toInt() ?? 0,
      rejectedCount: (summary['rejected_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CashShiftReportItemModel {
  final int id;
  final String? cashierName;
  final String status;
  final DateTime? openedAt;
  final DateTime? closedAt;
  final int openingCash;
  final int cashSales;
  final int cashIn;
  final int cashOut;
  final int refund;
  final int expectedCash;
  final int? countedCash;
  final int? difference;
  final String? closeNote;

  const CashShiftReportItemModel({
    required this.id,
    this.cashierName,
    required this.status,
    this.openedAt,
    this.closedAt,
    required this.openingCash,
    required this.cashSales,
    required this.cashIn,
    required this.cashOut,
    required this.refund,
    required this.expectedCash,
    this.countedCash,
    this.difference,
    this.closeNote,
  });

  factory CashShiftReportItemModel.fromJson(Map<String, dynamic> json) {
    return CashShiftReportItemModel(
      id: (json['id'] as num).toInt(),
      cashierName: json['cashier_name'] as String?,
      status: json['status'] as String? ?? 'open',
      openedAt: json['opened_at'] != null
          ? DateTime.tryParse(json['opened_at'] as String)
          : null,
      closedAt: json['closed_at'] != null
          ? DateTime.tryParse(json['closed_at'] as String)
          : null,
      openingCash: (json['opening_cash'] as num?)?.toInt() ?? 0,
      cashSales: (json['cash_sales'] as num?)?.toInt() ?? 0,
      cashIn: (json['cash_in'] as num?)?.toInt() ?? 0,
      cashOut: (json['cash_out'] as num?)?.toInt() ?? 0,
      refund: (json['refund'] as num?)?.toInt() ?? 0,
      expectedCash: (json['expected_cash'] as num?)?.toInt() ?? 0,
      countedCash: (json['counted_cash'] as num?)?.toInt(),
      difference: (json['difference'] as num?)?.toInt(),
      closeNote: json['close_note'] as String?,
    );
  }
}

class CashReportModel {
  final List<CashShiftReportItemModel> items;
  final int totalShifts;
  final int differenceShiftsCount;
  final int totalDifference;

  const CashReportModel({
    this.items = const [],
    this.totalShifts = 0,
    this.differenceShiftsCount = 0,
    this.totalDifference = 0,
  });

  factory CashReportModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    final summary = meta['summary'] as Map<String, dynamic>? ?? const {};
    return CashReportModel(
      items: raw
          .map(
            (e) => CashShiftReportItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      totalShifts: (summary['total_shifts'] as num?)?.toInt() ?? raw.length,
      differenceShiftsCount:
          (summary['difference_shifts_count'] as num?)?.toInt() ?? 0,
      totalDifference: (summary['total_difference'] as num?)?.toInt() ?? 0,
    );
  }
}

class AuditLogModel {
  final int id;
  final String action;
  final int? userId;
  final String? userName;
  final String? subjectType;
  final int? subjectId;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final DateTime? createdAt;

  const AuditLogModel({
    required this.id,
    required this.action,
    this.userId,
    this.userName,
    this.subjectType,
    this.subjectId,
    this.before,
    this.after,
    this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return AuditLogModel(
      id: (json['id'] as num).toInt(),
      action: json['action'] as String? ?? '',
      userId: (user?['id'] as num?)?.toInt(),
      userName: user?['name'] as String?,
      subjectType: json['subject_type'] as String?,
      subjectId: (json['subject_id'] as num?)?.toInt(),
      before: json['before'] is Map
          ? Map<String, dynamic>.from(json['before'] as Map)
          : null,
      after: json['after'] is Map
          ? Map<String, dynamic>.from(json['after'] as Map)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

class AuditLogPageModel {
  final List<AuditLogModel> items;
  final int currentPage;
  final int lastPage;
  final int total;

  const AuditLogPageModel({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
  });

  bool get hasMore => currentPage < lastPage;

  factory AuditLogPageModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return AuditLogPageModel(
      items: raw
          .map((e) => AuditLogModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? raw.length,
    );
  }
}
