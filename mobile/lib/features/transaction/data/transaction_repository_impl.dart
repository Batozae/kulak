import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/cashier_product.dart';
import '../domain/entities/customer.dart';
import '../domain/entities/pos_category.dart';
import '../domain/entities/sale.dart';
import '../domain/repositories/transaction_repository.dart';
import 'transaction_api.dart';

/// Implementasi TransactionRepository yang memetakan galat Dio ke ApiException.
class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionApi _api;

  TransactionRepositoryImpl(this._api);

  Never _handleError(Object error) {
    if (error is ApiException) {
      throw error;
    }
    if (error is DioException) {
      if (error.error is ApiException) {
        throw error.error as ApiException;
      }
      throw ApiException.fromDioException(error);
    }
    throw UnknownApiException(
      message: 'Terjadi kesalahan sistem: $error',
      originalError: error,
    );
  }

  @override
  Future<
    ({List<CashierProduct> items, int currentPage, int lastPage, int total})
  >
  getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 30,
  }) async {
    try {
      final result = await _api.getProducts(
        q: q,
        categoryId: categoryId,
        barcode: barcode,
        page: page,
        perPage: perPage,
      );
      return (
        items: result.items.cast<CashierProduct>(),
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        total: result.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<List<PosCategory>> getCategories() async {
    try {
      final items = await _api.getCategories();
      return items.cast<PosCategory>();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<List<Customer>> getCustomers() async {
    try {
      final items = await _api.getCustomers();
      return items.cast<Customer>();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Customer> createCustomer({
    required String name,
    required String phone,
  }) async {
    try {
      return await _api.createCustomer(name: name, phone: phone);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Customer> updateCustomer(
    int id, {
    required String name,
    required String phone,
  }) async {
    try {
      return await _api.updateCustomer(id, name: name, phone: phone);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Sale> createSale({
    required String idempotencyKey,
    required String status,
    int? customerId,
    required List<({int productId, int qty})> items,
    ({String method, int amount, String? reference})? payment,
  }) async {
    try {
      return await _api.createSale(
        idempotencyKey: idempotencyKey,
        status: status,
        customerId: customerId,
        items: items,
        payment: payment,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Sale> paySale(
    int saleId, {
    required String method,
    required int amount,
    String? reference,
  }) async {
    try {
      return await _api.paySale(
        saleId,
        method: method,
        amount: amount,
        reference: reference,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Sale> cancelSale(int saleId) async {
    try {
      return await _api.cancelSale(saleId);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({List<Sale> items, int currentPage, int lastPage, int total})>
  getSales({
    String? status,
    String? q,
    String? from,
    String? to,
    int? cashierId,
    int page = 1,
  }) async {
    try {
      final res = await _api.getSales(
        status: status,
        q: q,
        from: from,
        to: to,
        cashierId: cashierId,
        page: page,
      );
      return (
        items: res.items.cast<Sale>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<Sale> getSaleDetail(int saleId) async {
    try {
      return await _api.getSaleDetail(saleId);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<List<int>> getReceiptPdf(int saleId) async {
    try {
      return await _api.getReceiptPdf(saleId);
    } catch (e) {
      _handleError(e);
    }
  }
}

final transactionApiProvider = Provider<TransactionApi>((ref) {
  return TransactionApi(ref.watch(dioProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(ref.watch(transactionApiProvider));
});
