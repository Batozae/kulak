import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/inventory_summary.dart';
import '../domain/entities/purchase_invoice.dart';
import '../domain/entities/stock_movement.dart';
import '../domain/entities/stock_opname.dart';
import '../domain/repositories/stock_repository.dart';
import 'stock_api.dart';

/// Implementasi StockRepository yang memetakan galat Dio ke ApiException.
class StockRepositoryImpl implements StockRepository {
  final StockApi _api;

  StockRepositoryImpl(this._api);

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
    ({
      List<PurchaseInvoice> items,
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
    try {
      final res = await _api.getPurchaseInvoices(
        status: status,
        supplierId: supplierId,
        from: from,
        to: to,
        page: page,
      );
      return (
        items: res.items.cast<PurchaseInvoice>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<PurchaseInvoice> getPurchaseInvoiceDetail(int id) async {
    try {
      return await _api.getPurchaseInvoiceDetail(id);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<PurchaseInvoice> createPurchaseInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    try {
      return await _api.createPurchaseInvoice(
        supplierId: supplierId,
        invoiceDate: invoiceDate,
        referenceNo: referenceNo,
        items: items,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<PurchaseInvoice> updatePurchaseInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    try {
      return await _api.updatePurchaseInvoice(
        id,
        supplierId: supplierId,
        invoiceDate: invoiceDate,
        referenceNo: referenceNo,
        items: items,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<void> deletePurchaseInvoice(int id) async {
    try {
      await _api.deletePurchaseInvoice(id);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<PurchaseInvoice> receivePurchaseInvoice(int id) async {
    try {
      return await _api.receivePurchaseInvoice(id);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<InventorySummary> getInventorySummary() async {
    try {
      return await _api.getInventorySummary();
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({List<StockMovement> items, int currentPage, int lastPage, int total})>
  getStockMovements({
    int? productId,
    String? type,
    int page = 1,
  }) async {
    try {
      final res = await _api.getStockMovements(
        productId: productId,
        type: type,
        page: page,
      );
      return (
        items: res.items.cast<StockMovement>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<StockMovement> adjustStock({
    required int productId,
    required int qty,
    required String reason,
  }) async {
    try {
      return await _api.adjustStock(
        productId: productId,
        qty: qty,
        reason: reason,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<({List<StockOpname> items, int currentPage, int lastPage, int total})>
  getOpnames({int page = 1}) async {
    try {
      final res = await _api.getOpnames(page: page);
      return (
        items: res.items.cast<StockOpname>(),
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<StockOpname> getOpnameDetail(int id) async {
    try {
      return await _api.getOpnameDetail(id);
    } catch (e) {
      _handleError(e);
    }
  }

  @override
  Future<StockOpname> createOpname({
    String? note,
    required List<({int productId, int countedQty, String? reason})> items,
  }) async {
    try {
      return await _api.createOpname(note: note, items: items);
    } catch (e) {
      _handleError(e);
    }
  }
}

final stockApiProvider = Provider<StockApi>((ref) {
  return StockApi(ref.watch(dioProvider));
});

final stockRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepositoryImpl(ref.watch(stockApiProvider));
});
