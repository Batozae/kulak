import 'package:dio/dio.dart';

import 'models/cashier_product_model.dart';
import 'models/customer_model.dart';
import 'models/pos_category_model.dart';
import 'models/sale_model.dart';

/// Lapisan pemanggilan HTTP langsung ke endpoint transaksi, produk kasir, dan pelanggan (02 §4).
class TransactionApi {
  final Dio _dio;

  const TransactionApi(this._dio);

  Future<
    ({
      List<CashierProductModel> items,
      int currentPage,
      int lastPage,
      int total,
    })
  >
  getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 30,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (q != null && q.isNotEmpty) 'q': q,
      'category_id': ?categoryId,
      if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
    };

    final response = await _dio.get('/products', queryParameters: queryParams);
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => CashierProductModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<List<PosCategoryModel>> getCategories() async {
    final response = await _dio.get('/categories');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    return rawList
        .map((e) => PosCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CustomerModel>> getCustomers() async {
    final response = await _dio.get('/customers');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    return rawList
        .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CustomerModel> createCustomer({
    required String name,
    required String phone,
  }) async {
    final response = await _dio.post(
      '/customers',
      data: {'name': name.trim(), 'phone': phone.trim()},
    );
    final body = response.data as Map<String, dynamic>;
    return CustomerModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<CustomerModel> updateCustomer(
    int id, {
    required String name,
    required String phone,
  }) async {
    final response = await _dio.put(
      '/customers/$id',
      data: {'name': name.trim(), 'phone': phone.trim()},
    );
    final body = response.data as Map<String, dynamic>;
    return CustomerModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<SaleModel> createSale({
    required String idempotencyKey,
    required String status,
    int? customerId,
    required List<({int productId, int qty})> items,
    ({String method, int amount, String? reference})? payment,
  }) async {
    final payload = <String, dynamic>{
      'idempotency_key': idempotencyKey,
      'status': status,
      'customer_id': ?customerId,
      'items': items
          .map((it) => {'product_id': it.productId, 'qty': it.qty})
          .toList(),
      if (payment != null)
        'payment': {
          'method': payment.method,
          'amount': payment.amount,
          if (payment.reference != null && payment.reference!.trim().isNotEmpty)
            'reference': payment.reference!.trim(),
        },
    };

    final response = await _dio.post('/sales', data: payload);
    final body = response.data as Map<String, dynamic>;
    return SaleModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<SaleModel> paySale(
    int saleId, {
    required String method,
    required int amount,
    String? reference,
  }) async {
    final payload = <String, dynamic>{
      'payment': {
        'method': method,
        'amount': amount,
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
      },
    };

    final response = await _dio.post('/sales/$saleId/pay', data: payload);
    final body = response.data as Map<String, dynamic>;
    return SaleModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<SaleModel> cancelSale(int saleId) async {
    final response = await _dio.post('/sales/$saleId/cancel');
    final body = response.data as Map<String, dynamic>;
    return SaleModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<({List<SaleModel> items, int currentPage, int lastPage, int total})>
  getSales({
    String? status,
    String? q,
    String? from,
    String? to,
    int? cashierId,
    int page = 1,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      if (status != null && status.isNotEmpty) 'status': status,
      if (q != null && q.isNotEmpty) 'q': q,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
      'cashier_id': ?cashierId,
    };

    final response = await _dio.get('/sales', queryParameters: queryParams);
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    final items = rawList
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return (
      items: items,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<SaleModel> getSaleDetail(int saleId) async {
    final response = await _dio.get('/sales/$saleId');
    final body = response.data as Map<String, dynamic>;
    return SaleModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<int>> getReceiptPdf(int saleId) async {
    final response = await _dio.get<List<int>>(
      '/sales/$saleId/receipt',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data ?? const [];
  }
}
