import 'package:dio/dio.dart';

import 'models/inventory_summary_model.dart';
import 'models/purchase_invoice_model.dart';
import 'models/stock_movement_model.dart';
import 'models/stock_opname_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint stok & faktur pembelian (02 §4).
class StockApi {
  final Dio _dio;

  const StockApi(this._dio);

  Future<
    ({
      List<PurchaseInvoiceModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getPurchaseInvoices({
    String? status,
    int? supplierId,
    String? from,
    String? to,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      if (status != null && status.isNotEmpty) 'status': status,
      'supplier_id': ?supplierId,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };

    final response = await _dio.get(
      '/purchase-invoices',
      queryParameters: queryParams,
    );
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => PurchaseInvoiceModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<PurchaseInvoiceModel> getPurchaseInvoiceDetail(int id) async {
    final response = await _dio.get('/purchase-invoices/$id');
    final body = response.data as Map<String, dynamic>;
    return PurchaseInvoiceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<PurchaseInvoiceModel> createPurchaseInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    final response = await _dio.post(
      '/purchase-invoices',
      data: _buildPayload(
        supplierId: supplierId,
        invoiceDate: invoiceDate,
        referenceNo: referenceNo,
        items: items,
      ),
    );
    final body = response.data as Map<String, dynamic>;
    return PurchaseInvoiceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<PurchaseInvoiceModel> updatePurchaseInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    final response = await _dio.put(
      '/purchase-invoices/$id',
      data: _buildPayload(
        supplierId: supplierId,
        invoiceDate: invoiceDate,
        referenceNo: referenceNo,
        items: items,
      ),
    );
    final body = response.data as Map<String, dynamic>;
    return PurchaseInvoiceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deletePurchaseInvoice(int id) async {
    await _dio.delete('/purchase-invoices/$id');
  }

  Future<PurchaseInvoiceModel> receivePurchaseInvoice(int id) async {
    final response = await _dio.post('/purchase-invoices/$id/receive');
    final body = response.data as Map<String, dynamic>;
    return PurchaseInvoiceModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  // ─── Stok & Opname ─────────────────────────────────────────────────────────

  Future<InventorySummaryModel> getInventorySummary() async {
    final response = await _dio.get('/inventory/summary');
    final body = response.data as Map<String, dynamic>;
    return InventorySummaryModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<
    ({
      List<StockMovementModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getStockMovements({
    int? productId,
    String? type,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'product_id': ?productId,
      if (type != null && type.isNotEmpty) 'type': type,
    };

    final response = await _dio.get(
      '/stock/movements',
      queryParameters: queryParams,
    );
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => StockMovementModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<StockMovementModel> adjustStock({
    required int productId,
    required int qty,
    required String reason,
  }) async {
    final response = await _dio.post(
      '/stock/adjustments',
      data: {
        'product_id': productId,
        'qty': qty,
        'reason': reason.trim(),
      },
    );
    final body = response.data as Map<String, dynamic>;
    return StockMovementModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<
    ({
      List<StockOpnameModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getOpnames({int page = 1}) async {
    final response = await _dio.get(
      '/stock/opnames',
      queryParameters: {'page': page},
    );
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => StockOpnameModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<StockOpnameModel> getOpnameDetail(int id) async {
    final response = await _dio.get('/stock/opnames/$id');
    final body = response.data as Map<String, dynamic>;
    return StockOpnameModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<StockOpnameModel> createOpname({
    String? note,
    required List<({int productId, int countedQty, String? reason})> items,
  }) async {
    final trimmedNote = note?.trim();
    final response = await _dio.post(
      '/stock/opnames',
      data: {
        'note': (trimmedNote != null && trimmedNote.isNotEmpty)
            ? trimmedNote
            : null,
        'items': items
            .map(
              (it) => {
                'product_id': it.productId,
                'counted_qty': it.countedQty,
                if (it.reason != null && it.reason!.trim().isNotEmpty)
                  'reason': it.reason!.trim(),
              },
            )
            .toList(),
      },
    );
    final body = response.data as Map<String, dynamic>;
    return StockOpnameModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Map<String, dynamic> _buildPayload({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) {
    final trimmedRef = referenceNo?.trim();
    return {
      'supplier_id': supplierId,
      'invoice_date': invoiceDate,
      'reference_no': (trimmedRef != null && trimmedRef.isNotEmpty)
          ? trimmedRef
          : null,
      'items': items
          .map(
            (it) => {
              'product_id': it.productId,
              'qty': it.qty,
              'unit_cost': it.unitCost,
            },
          )
          .toList(),
    };
  }
}
