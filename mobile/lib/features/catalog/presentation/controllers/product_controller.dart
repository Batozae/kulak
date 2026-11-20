import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog_repository.dart';
import '../../data/models/pagination_meta.dart';
import '../../data/models/product_model.dart';

/// State untuk daftar produk, pencarian, filter, dan paginasi (Fase 5 Modul Katalog).
class ProductListState {
  final List<ProductModel> products;
  final PaginationMeta? meta;
  final String searchQuery;
  final int? selectedCategoryId;
  final bool isLoadingMore;

  const ProductListState({
    this.products = const [],
    this.meta,
    this.searchQuery = '',
    this.selectedCategoryId,
    this.isLoadingMore = false,
  });

  ProductListState copyWith({
    List<ProductModel>? products,
    PaginationMeta? meta,
    String? searchQuery,
    int? selectedCategoryId,
    bool clearCategory = false,
    bool? isLoadingMore,
  }) {
    return ProductListState(
      products: products ?? this.products,
      meta: meta ?? this.meta,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class ProductController extends AsyncNotifier<ProductListState> {
  Timer? _debounceTimer;
  int _searchRequestId = 0;
  String _activeSearchQuery = '';
  Completer<void>? _searchCompleter;

  @override
  Future<ProductListState> build() async {
    ref.onDispose(() {
      _debounceTimer?.cancel();
    });
    _activeSearchQuery = '';
    _searchRequestId = 0;
    return _fetchProducts(page: 1, query: '', categoryId: null);
  }

  Future<ProductListState> _fetchProducts({
    required int page,
    required String query,
    required int? categoryId,
  }) async {
    final repo = ref.read(catalogRepositoryProvider);
    final result = await repo.getProducts(
      q: query,
      categoryId: categoryId,
      page: page,
      perPage: 30,
    );

    return ProductListState(
      products: result.items,
      meta: result.meta,
      searchQuery: query,
      selectedCategoryId: categoryId,
      isLoadingMore: false,
    );
  }

  /// Memperbarui kata kunci pencarian dengan debounce 400 ms sebelum memanggil API.
  /// Mengabaikan respons lama jika query sudah berubah.
  Future<void> search(
    String query, {
    Duration debounceDuration = const Duration(milliseconds: 400),
  }) {
    _debounceTimer?.cancel();
    _activeSearchQuery = query;
    final currentRequestId = ++_searchRequestId;

    if (_searchCompleter != null && !_searchCompleter!.isCompleted) {
      _searchCompleter!.complete();
    }
    final completer = Completer<void>();
    _searchCompleter = completer;

    void executeFetch() async {
      final current = state.value;
      final currentCat = current?.selectedCategoryId;

      state = const AsyncLoading();

      try {
        final result = await _fetchProducts(
          page: 1,
          query: query,
          categoryId: currentCat,
        );

        // Abaikan respons lama bila query sudah berubah atau ada request baru
        if (currentRequestId != _searchRequestId ||
            query != _activeSearchQuery) {
          if (!completer.isCompleted) completer.complete();
          return;
        }

        state = AsyncData(result);
        if (!completer.isCompleted) completer.complete();
      } catch (e, st) {
        // Abaikan galat dari request usang
        if (currentRequestId != _searchRequestId ||
            query != _activeSearchQuery) {
          if (!completer.isCompleted) completer.complete();
          return;
        }
        state = AsyncError(e, st);
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    }

    if (debounceDuration == Duration.zero) {
      executeFetch();
    } else {
      _debounceTimer = Timer(debounceDuration, executeFetch);
    }

    return completer.future;
  }

  /// Memfilter berdasarkan kategori dan memuat ulang dari halaman 1.
  Future<void> filterCategory(int? categoryId) async {
    _debounceTimer?.cancel();
    final currentRequestId = ++_searchRequestId;
    final currentQuery = _activeSearchQuery;

    state = const AsyncLoading();

    try {
      final result = await _fetchProducts(
        page: 1,
        query: currentQuery,
        categoryId: categoryId,
      );
      if (currentRequestId != _searchRequestId) return;
      state = AsyncData(result);
    } catch (e, st) {
      if (currentRequestId != _searchRequestId) return;
      state = AsyncError(e, st);
    }
  }

  /// Memuat ulang daftar produk sesuai filter aktif.
  Future<void> refresh() async {
    _debounceTimer?.cancel();
    final currentRequestId = ++_searchRequestId;
    final current = state.value;
    final query = current?.searchQuery ?? _activeSearchQuery;
    final categoryId = current?.selectedCategoryId;

    state = const AsyncLoading();

    try {
      final result = await _fetchProducts(
        page: 1,
        query: query,
        categoryId: categoryId,
      );
      if (currentRequestId != _searchRequestId) return;
      state = AsyncData(result);
    } catch (e, st) {
      if (currentRequestId != _searchRequestId) return;
      state = AsyncError(e, st);
    }
  }

  /// Paginasi: memuat halaman berikutnya dan menambahkan ke daftar yang ada.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore) return;
    if (current.meta == null || !current.meta!.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final nextPage = current.meta!.currentPage + 1;
      final result = await repo.getProducts(
        q: current.searchQuery,
        categoryId: current.selectedCategoryId,
        page: nextPage,
        perPage: current.meta!.perPage,
      );

      state = AsyncData(
        current.copyWith(
          products: [...current.products, ...result.items],
          meta: result.meta,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      state = AsyncError(e, st);
    }
  }

  /// Membuat produk baru beserta unggah foto opsional.
  Future<ProductModel> createProduct(
    Map<String, dynamic> data, {
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final repo = ref.read(catalogRepositoryProvider);
    ProductModel product = await repo.createProduct(data);

    if (imageBytes != null && imageFilename != null) {
      product = await repo.uploadProductImage(
        product.id,
        imageBytes,
        imageFilename,
      );
    }

    await refresh();
    return product;
  }

  /// Memperbarui produk beserta unggah/hapus foto opsional.
  Future<ProductModel> updateProduct(
    int id,
    Map<String, dynamic> data, {
    List<int>? imageBytes,
    String? imageFilename,
    bool deleteImage = false,
  }) async {
    final repo = ref.read(catalogRepositoryProvider);
    ProductModel product = await repo.updateProduct(id, data);

    if (deleteImage) {
      product = await repo.deleteProductImage(id);
    } else if (imageBytes != null && imageFilename != null) {
      product = await repo.uploadProductImage(id, imageBytes, imageFilename);
    }

    await refresh();
    return product;
  }

  /// Menghapus produk secara lembut (soft delete/nonaktif).
  Future<void> deleteProduct(int id) async {
    final repo = ref.read(catalogRepositoryProvider);
    await repo.deleteProduct(id);

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          products: current.products.where((p) => p.id != id).toList(),
        ),
      );
    }
  }
}

final productControllerProvider =
    AsyncNotifierProvider<ProductController, ProductListState>(
      ProductController.new,
    );
