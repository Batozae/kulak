import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/presentation/controllers/product_controller.dart';
import '../../data/stock_repository_impl.dart';
import '../../domain/entities/inventory_summary.dart';
import '../../domain/entities/stock_movement.dart';
import '../../domain/entities/stock_opname.dart';

/// Provider ringkasan inventaris (GET /inventory/summary).
final inventorySummaryProvider = FutureProvider.autoDispose<InventorySummary>((
  ref,
) async {
  return ref.watch(stockRepositoryProvider).getInventorySummary();
});

/// State riwayat pergerakan stok dengan filter produk/tipe dan paginasi.
class StockMovementsState {
  final List<StockMovement> movements;
  final int currentPage;
  final int lastPage;
  final int total;
  final int? productIdFilter;
  final String? productNameFilter;
  final String? typeFilter;
  final bool isLoadingMore;

  const StockMovementsState({
    this.movements = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.productIdFilter,
    this.productNameFilter,
    this.typeFilter,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  StockMovementsState copyWith({
    List<StockMovement>? movements,
    int? currentPage,
    int? lastPage,
    int? total,
    int? productIdFilter,
    String? productNameFilter,
    bool clearProductFilter = false,
    String? typeFilter,
    bool clearTypeFilter = false,
    bool? isLoadingMore,
  }) {
    return StockMovementsState(
      movements: movements ?? this.movements,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      productIdFilter: clearProductFilter
          ? null
          : (productIdFilter ?? this.productIdFilter),
      productNameFilter: clearProductFilter
          ? null
          : (productNameFilter ?? this.productNameFilter),
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class StockMovementsController extends AsyncNotifier<StockMovementsState> {
  @override
  Future<StockMovementsState> build() async {
    return _fetch(page: 1);
  }

  Future<StockMovementsState> _fetch({
    required int page,
    int? productId,
    String? productName,
    String? type,
  }) async {
    final res = await ref
        .read(stockRepositoryProvider)
        .getStockMovements(productId: productId, type: type, page: page);
    return StockMovementsState(
      movements: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      productIdFilter: productId,
      productNameFilter: productName,
      typeFilter: type,
    );
  }

  Future<void> setFilters({
    int? productId,
    String? productName,
    bool clearProduct = false,
    String? type,
    bool clearType = false,
  }) async {
    final current = state.value;
    final nextProductId = clearProduct
        ? null
        : (productId ?? current?.productIdFilter);
    final nextProductName = clearProduct
        ? null
        : (productName ?? current?.productNameFilter);
    final nextType = clearType ? null : (type ?? current?.typeFilter);

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        productId: nextProductId,
        productName: nextProductName,
        type: nextType,
      ),
    );
  }

  Future<void> refresh() async {
    final current = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        productId: current?.productIdFilter,
        productName: current?.productNameFilter,
        type: current?.typeFilter,
      ),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetch(
        page: current.currentPage + 1,
        productId: current.productIdFilter,
        productName: current.productNameFilter,
        type: current.typeFilter,
      );
      state = AsyncData(
        current.copyWith(
          movements: [...current.movements, ...next.movements],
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

  /// Mengurangi stok via POST /stock/adjustments dan menyegarkan ringkasan & produk.
  Future<StockMovement> adjustStock({
    required int productId,
    required int qty,
    required String reason,
  }) async {
    final movement = await ref
        .read(stockRepositoryProvider)
        .adjustStock(productId: productId, qty: qty, reason: reason);

    final current = state.value;
    if (current != null) {
      final matchesProduct =
          current.productIdFilter == null ||
          current.productIdFilter == productId;
      final matchesType =
          current.typeFilter == null || current.typeFilter == 'manual';
      if (matchesProduct && matchesType) {
        state = AsyncData(
          current.copyWith(
            movements: [movement, ...current.movements],
            total: current.total + 1,
          ),
        );
      }
    }

    ref.invalidate(inventorySummaryProvider);
    if (ref.exists(productControllerProvider)) {
      ref.read(productControllerProvider.notifier).refresh();
    }

    return movement;
  }
}

final stockMovementsControllerProvider =
    AsyncNotifierProvider<StockMovementsController, StockMovementsState>(
      StockMovementsController.new,
    );

/// State riwayat stock opname dengan paginasi.
class StockOpnamesState {
  final List<StockOpname> opnames;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool isLoadingMore;

  const StockOpnamesState({
    this.opnames = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  StockOpnamesState copyWith({
    List<StockOpname>? opnames,
    int? currentPage,
    int? lastPage,
    int? total,
    bool? isLoadingMore,
  }) {
    return StockOpnamesState(
      opnames: opnames ?? this.opnames,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class StockOpnamesController extends AsyncNotifier<StockOpnamesState> {
  @override
  Future<StockOpnamesState> build() async {
    return _fetch(page: 1);
  }

  Future<StockOpnamesState> _fetch({required int page}) async {
    final res = await ref.read(stockRepositoryProvider).getOpnames(page: page);
    return StockOpnamesState(
      opnames: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(page: 1));
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetch(page: current.currentPage + 1);
      state = AsyncData(
        current.copyWith(
          opnames: [...current.opnames, ...next.opnames],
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

  /// Mengirim stock opname baru dan menyegarkan ringkasan, pergerakan stok, & produk.
  Future<StockOpname> createOpname({
    String? note,
    required List<({int productId, int countedQty, String? reason})> items,
  }) async {
    final created = await ref
        .read(stockRepositoryProvider)
        .createOpname(note: note, items: items);

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          opnames: [created, ...current.opnames],
          total: current.total + 1,
        ),
      );
    }

    ref.invalidate(inventorySummaryProvider);
    if (ref.exists(stockMovementsControllerProvider)) {
      ref.read(stockMovementsControllerProvider.notifier).refresh();
    }
    if (ref.exists(productControllerProvider)) {
      ref.read(productControllerProvider.notifier).refresh();
    }

    return created;
  }
}

final stockOpnamesControllerProvider =
    AsyncNotifierProvider<StockOpnamesController, StockOpnamesState>(
      StockOpnamesController.new,
    );

/// Provider detail stock opname.
final stockOpnameDetailProvider = FutureProvider.autoDispose
    .family<StockOpname, int>((ref, id) async {
      return ref.watch(stockRepositoryProvider).getOpnameDetail(id);
    });
