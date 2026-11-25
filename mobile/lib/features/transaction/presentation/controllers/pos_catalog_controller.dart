import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/transaction_repository_impl.dart';
import '../../domain/entities/cashier_product.dart';
import '../../domain/entities/pos_category.dart';

/// State katalog kasir untuk layar Jual.
class PosCatalogState {
  final List<CashierProduct> products;
  final int currentPage;
  final int lastPage;
  final int total;
  final String searchQuery;
  final int? selectedCategoryId;
  final bool isRefreshing;
  final bool isLoadingMore;

  const PosCatalogState({
    this.products = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.searchQuery = '',
    this.selectedCategoryId,
    this.isRefreshing = false,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  PosCatalogState copyWith({
    List<CashierProduct>? products,
    int? currentPage,
    int? lastPage,
    int? total,
    String? searchQuery,
    int? selectedCategoryId,
    bool clearCategory = false,
    bool? isRefreshing,
    bool? isLoadingMore,
  }) {
    return PosCatalogState(
      products: products ?? this.products,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Controller katalog kasir dengan debounce 400 ms dan pemindaian barcode Enter.
class PosCatalogController extends AsyncNotifier<PosCatalogState> {
  Timer? _debounceTimer;
  int _requestId = 0;
  String _activeQuery = '';

  @override
  Future<PosCatalogState> build() async {
    ref.onDispose(() {
      _debounceTimer?.cancel();
    });
    _activeQuery = '';
    _requestId = 0;
    return _fetchProducts(page: 1, query: '', categoryId: null);
  }

  Future<PosCatalogState> _fetchProducts({
    required int page,
    required String query,
    required int? categoryId,
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    final res = await repo.getProducts(
      q: query,
      categoryId: categoryId,
      page: page,
      perPage: 30,
    );
    return PosCatalogState(
      products: res.items.where((p) => p.isActive).toList(),
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      searchQuery: query,
      selectedCategoryId: categoryId,
    );
  }

  /// Pencarian nama/barcode dengan debounce 400 ms; mempertahankan data lama saat memuat ulang.
  void search(
    String query, {
    Duration debounceDuration = const Duration(milliseconds: 400),
  }) {
    _debounceTimer?.cancel();
    _activeQuery = query;
    final reqId = ++_requestId;

    void execute() async {
      final previous = state.value;
      final categoryId = previous?.selectedCategoryId;

      if (previous != null) {
        state = AsyncData(
          previous.copyWith(searchQuery: query, isRefreshing: true),
        );
      } else {
        state = const AsyncLoading();
      }

      try {
        final next = await _fetchProducts(
          page: 1,
          query: query,
          categoryId: categoryId,
        );
        if (reqId != _requestId || query != _activeQuery) return;
        state = AsyncData(next);
      } catch (e, st) {
        if (reqId != _requestId || query != _activeQuery) return;
        state = AsyncError(e, st);
      }
    }

    if (debounceDuration == Duration.zero) {
      execute();
    } else {
      _debounceTimer = Timer(debounceDuration, execute);
    }
  }

  Future<void> filterCategory(int? categoryId) async {
    _debounceTimer?.cancel();
    final reqId = ++_requestId;
    final previous = state.value;

    if (previous != null) {
      state = AsyncData(
        previous.copyWith(
          selectedCategoryId: categoryId,
          clearCategory: categoryId == null,
          isRefreshing: true,
        ),
      );
    } else {
      state = const AsyncLoading();
    }

    try {
      final next = await _fetchProducts(
        page: 1,
        query: _activeQuery,
        categoryId: categoryId,
      );
      if (reqId != _requestId) return;
      state = AsyncData(next);
    } catch (e, st) {
      if (reqId != _requestId) return;
      state = AsyncError(e, st);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetchProducts(
        page: current.currentPage + 1,
        query: current.searchQuery,
        categoryId: current.selectedCategoryId,
      );
      state = AsyncData(
        current.copyWith(
          products: [...current.products, ...next.products],
          currentPage: next.currentPage,
          lastPage: next.lastPage,
          total: next.total,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> refresh() async {
    final current = state.value;
    final query = current?.searchQuery ?? _activeQuery;
    final catId = current?.selectedCategoryId;
    final reqId = ++_requestId;

    if (current != null) {
      state = AsyncData(current.copyWith(isRefreshing: true));
    } else {
      state = const AsyncLoading();
    }

    try {
      final next = await _fetchProducts(
        page: 1,
        query: query,
        categoryId: catId,
      );
      if (reqId != _requestId) return;
      state = AsyncData(next);
    } catch (e, st) {
      if (reqId != _requestId) return;
      state = AsyncError(e, st);
    }
  }

  /// Pencarian persis lewat ?barcode= saat kasir menekan Enter (pemindai USB).
  Future<List<CashierProduct>> searchByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return const [];
    final repo = ref.read(transactionRepositoryProvider);
    final res = await repo.getProducts(barcode: trimmed, page: 1, perPage: 5);
    return res.items.where((p) => p.isActive).toList();
  }
}

final posCatalogControllerProvider =
    AsyncNotifierProvider<PosCatalogController, PosCatalogState>(
      PosCatalogController.new,
    );

/// Provider daftar kategori untuk chip filter layar Jual.
final posCategoriesProvider = FutureProvider.autoDispose<List<PosCategory>>((
  ref,
) async {
  return ref.watch(transactionRepositoryProvider).getCategories();
});
