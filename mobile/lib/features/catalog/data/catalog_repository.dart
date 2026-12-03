import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import 'catalog_api.dart';
import 'models/category_model.dart';
import 'models/customer_report_model.dart';
import 'models/pagination_meta.dart';
import 'models/product_model.dart';
import 'models/promo_model.dart';
import 'models/supplier_model.dart';

/// Repository konkret untuk modul katalog (Dokumen 05 Bagian 2: modul ringkas tanpa interface terpisah).
class CatalogRepository {
  final CatalogApi _api;

  CatalogRepository(this._api);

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

  // ─── Produk ────────────────────────────────────────────────────────────────
  Future<({List<ProductModel> items, PaginationMeta meta})> getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 50,
  }) async {
    try {
      return await _api.getProducts(
        q: q,
        categoryId: categoryId,
        barcode: barcode,
        page: page,
        perPage: perPage,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ProductModel> createProduct(Map<String, dynamic> data) async {
    try {
      return await _api.createProduct(data);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ProductModel> updateProduct(int id, Map<String, dynamic> data) async {
    try {
      return await _api.updateProduct(id, data);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      await _api.deleteProduct(id);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ProductModel> uploadProductImage(
    int id,
    List<int> bytes,
    String filename,
  ) async {
    try {
      return await _api.uploadProductImage(id, bytes, filename);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<ProductModel> deleteProductImage(int id) async {
    try {
      return await _api.deleteProductImage(id);
    } catch (e) {
      _handleError(e);
    }
  }

  // ─── Kategori ──────────────────────────────────────────────────────────────
  Future<List<CategoryModel>> getCategories() async {
    try {
      return await _api.getCategories();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CategoryModel> createCategory(String name) async {
    try {
      return await _api.createCategory(name);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<CategoryModel> updateCategory(int id, String name) async {
    try {
      return await _api.updateCategory(id, name);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      await _api.deleteCategory(id);
    } catch (e) {
      _handleError(e);
    }
  }

  // ─── Supplier ──────────────────────────────────────────────────────────────
  Future<List<SupplierModel>> getSuppliers() async {
    try {
      return await _api.getSuppliers();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<SupplierModel> createSupplier({
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    try {
      return await _api.createSupplier(
        name: name,
        phone: phone,
        leadTimeDays: leadTimeDays,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<SupplierModel> updateSupplier(
    int id, {
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    try {
      return await _api.updateSupplier(
        id,
        name: name,
        phone: phone,
        leadTimeDays: leadTimeDays,
      );
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> deleteSupplier(int id) async {
    try {
      await _api.deleteSupplier(id);
    } catch (e) {
      _handleError(e);
    }
  }

  // ─── Promo ─────────────────────────────────────────────────────────────────
  Future<List<PromoModel>> getPromos() async {
    try {
      return await _api.getPromos();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<PromoModel> createPromo(Map<String, dynamic> data) async {
    try {
      return await _api.createPromo(data);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<PromoModel> updatePromo(int id, Map<String, dynamic> data) async {
    try {
      return await _api.updatePromo(id, data);
    } catch (e) {
      _handleError(e);
    }
  }

  Future<PromoModel> deletePromo(int id) async {
    try {
      return await _api.deletePromo(id);
    } catch (e) {
      _handleError(e);
    }
  }

  // ─── Laporan Pelanggan ─────────────────────────────────────────────────────
  Future<CustomersReportModel> getCustomersReport({
    String? from,
    String? to,
    String sort = 'spend',
    int limit = 50,
  }) async {
    try {
      return await _api.getCustomersReport(
        from: from,
        to: to,
        sort: sort,
        limit: limit,
      );
    } catch (e) {
      _handleError(e);
    }
  }
}

final catalogApiProvider = Provider<CatalogApi>((ref) {
  return CatalogApi(ref.watch(dioProvider));
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(catalogApiProvider));
});
