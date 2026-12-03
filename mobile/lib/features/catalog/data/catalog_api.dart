import 'package:dio/dio.dart';

import 'models/category_model.dart';
import 'models/customer_report_model.dart';
import 'models/pagination_meta.dart';
import 'models/product_model.dart';
import 'models/promo_model.dart';
import 'models/supplier_model.dart';

/// Lapisan pemanggilan HTTP API langsung untuk fitur katalog (Dokumen 02 Bagian 4).
class CatalogApi {
  final Dio _dio;

  const CatalogApi(this._dio);

  // ─── Produk ────────────────────────────────────────────────────────────────
  Future<({List<ProductModel> items, PaginationMeta meta})> getProducts({
    String? q,
    int? categoryId,
    String? barcode,
    int page = 1,
    int perPage = 50,
    bool includeInactive = true,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (includeInactive) 'include_inactive': 1,
      if (q != null && q.isNotEmpty) 'q': q,
      'category_id': ?categoryId,
      if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
    };

    final response = await _dio.get('/products', queryParameters: queryParams);
    final data = response.data as Map<String, dynamic>;

    final rawList = data['data'] as List<dynamic>? ?? [];
    final items = rawList
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final metaJson = data['meta'] as Map<String, dynamic>? ?? {};
    final meta = PaginationMeta.fromJson(metaJson);

    return (items: items, meta: meta);
  }

  Future<ProductModel> createProduct(Map<String, dynamic> data) async {
    final response = await _dio.post('/products', data: data);
    final body = response.data as Map<String, dynamic>;
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> updateProduct(int id, Map<String, dynamic> data) async {
    final response = await _dio.put('/products/$id', data: data);
    final body = response.data as Map<String, dynamic>;
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProduct(int id) async {
    await _dio.delete('/products/$id');
  }

  Future<ProductModel> uploadProductImage(
    int id,
    List<int> bytes,
    String filename,
  ) async {
    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: filename),
    });

    final response = await _dio.post('/products/$id/image', data: formData);
    final body = response.data as Map<String, dynamic>;
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> deleteProductImage(int id) async {
    final response = await _dio.delete('/products/$id/image');
    final body = response.data as Map<String, dynamic>;
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  // ─── Kategori ──────────────────────────────────────────────────────────────
  Future<List<CategoryModel>> getCategories() async {
    final response = await _dio.get('/categories');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? [];
    return rawList
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CategoryModel> createCategory(String name) async {
    final response = await _dio.post('/categories', data: {'name': name});
    final body = response.data as Map<String, dynamic>;
    return CategoryModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<CategoryModel> updateCategory(int id, String name) async {
    final response = await _dio.put('/categories/$id', data: {'name': name});
    final body = response.data as Map<String, dynamic>;
    return CategoryModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCategory(int id) async {
    await _dio.delete('/categories/$id');
  }

  // ─── Supplier ──────────────────────────────────────────────────────────────
  Future<List<SupplierModel>> getSuppliers() async {
    final response = await _dio.get('/suppliers');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? [];
    return rawList
        .map((e) => SupplierModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupplierModel> createSupplier({
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final response = await _dio.post(
      '/suppliers',
      data: {
        'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'lead_time_days': ?leadTimeDays,
      },
    );
    final body = response.data as Map<String, dynamic>;
    return SupplierModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<SupplierModel> updateSupplier(
    int id, {
    required String name,
    String? phone,
    int? leadTimeDays,
  }) async {
    final response = await _dio.put(
      '/suppliers/$id',
      data: {
        'name': name,
        'phone': phone,
        'lead_time_days': ?leadTimeDays,
      },
    );
    final body = response.data as Map<String, dynamic>;
    return SupplierModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteSupplier(int id) async {
    await _dio.delete('/suppliers/$id');
  }

  // ─── Promo ─────────────────────────────────────────────────────────────────
  Future<List<PromoModel>> getPromos() async {
    final response = await _dio.get('/promos');
    final body = response.data as Map<String, dynamic>;
    final rawList = body['data'] as List<dynamic>? ?? const [];
    return rawList
        .map((e) => PromoModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PromoModel> createPromo(Map<String, dynamic> data) async {
    final response = await _dio.post('/promos', data: data);
    final body = response.data as Map<String, dynamic>;
    return PromoModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<PromoModel> updatePromo(int id, Map<String, dynamic> data) async {
    final response = await _dio.put('/promos/$id', data: data);
    final body = response.data as Map<String, dynamic>;
    return PromoModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<PromoModel> deletePromo(int id) async {
    final response = await _dio.delete('/promos/$id');
    final body = response.data as Map<String, dynamic>;
    return PromoModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  // ─── Laporan Pelanggan ─────────────────────────────────────────────────────
  Future<CustomersReportModel> getCustomersReport({
    String? from,
    String? to,
    String sort = 'spend',
    int limit = 50,
  }) async {
    final query = <String, dynamic>{
      'sort': sort,
      'limit': limit,
      if (from != null && from.trim().isNotEmpty) 'from': from.trim(),
      if (to != null && to.trim().isNotEmpty) 'to': to.trim(),
    };
    final response = await _dio.get(
      '/reports/customers',
      queryParameters: query,
    );
    return CustomersReportModel.fromJson(response.data as Map<String, dynamic>);
  }
}
