import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../stock/presentation/controllers/purchase_invoice_controller.dart';
import '../../data/prediction_repository_impl.dart';
import '../../domain/entities/prediction.dart';

/// State daftar prediksi (dipakai untuk tab Perlu Belanja dan Semua).
class PredictionListState {
  final List<Prediction> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final int? supplierId;
  final String? abc;
  final bool isLoadingMore;

  const PredictionListState({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.supplierId,
    this.abc,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  PredictionListState copyWith({
    List<Prediction>? items,
    int? currentPage,
    int? lastPage,
    int? total,
    int? supplierId,
    bool clearSupplier = false,
    String? abc,
    bool clearAbc = false,
    bool? isLoadingMore,
  }) {
    return PredictionListState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      supplierId: clearSupplier ? null : (supplierId ?? this.supplierId),
      abc: clearAbc ? null : (abc ?? this.abc),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Controller daftar prediksi dengan filter supplier, ABC, dan paginasi.
class PredictionListController extends AsyncNotifier<PredictionListState> {
  PredictionListController({required this.needsRestockOnly});

  final bool needsRestockOnly;

  @override
  Future<PredictionListState> build() async {
    return _fetch(page: 1);
  }

  Future<PredictionListState> _fetch({
    required int page,
    int? supplierId,
    String? abc,
  }) async {
    final res = await ref
        .read(predictionRepositoryProvider)
        .getPredictions(
          needsRestock: needsRestockOnly ? true : null,
          supplierId: supplierId,
          abc: abc,
          page: page,
        );
    return PredictionListState(
      items: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      supplierId: supplierId,
      abc: abc,
    );
  }

  Future<void> setFilters({
    int? supplierId,
    bool clearSupplier = false,
    String? abc,
    bool clearAbc = false,
  }) async {
    final current = state.value;
    final nextSupplier = clearSupplier
        ? null
        : (supplierId ?? current?.supplierId);
    final nextAbc = clearAbc ? null : (abc ?? current?.abc);

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(page: 1, supplierId: nextSupplier, abc: nextAbc),
    );
  }

  Future<void> refresh() async {
    final current = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        supplierId: current?.supplierId,
        abc: current?.abc,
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
        supplierId: current.supplierId,
        abc: current.abc,
      );
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...next.items],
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
}

final restockPredictionListControllerProvider =
    AsyncNotifierProvider<PredictionListController, PredictionListState>(
      () => PredictionListController(needsRestockOnly: true),
    );

final allPredictionListControllerProvider =
    AsyncNotifierProvider<PredictionListController, PredictionListState>(
      () => PredictionListController(needsRestockOnly: false),
    );

/// Controller pilihan produk (checkbox) pada tab Perlu Belanja.
class PredictionSelectionController extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void toggle(int productId) {
    if (state.contains(productId)) {
      state = {...state}..remove(productId);
    } else {
      state = {...state, productId};
    }
  }

  void clear() {
    state = const {};
  }
}

final predictionSelectionProvider =
    NotifierProvider<PredictionSelectionController, Set<int>>(
      PredictionSelectionController.new,
    );

/// Controller pembuatan draf faktur otomatis dari saran belanja & hitung ulang prediksi.
class PredictionActionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<FromSuggestionsResult> createDrafts({
    int? supplierId,
    List<int>? productIds,
  }) async {
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(predictionRepositoryProvider)
          .createDraftsFromSuggestions(
            supplierId: supplierId,
            productIds: productIds != null && productIds.isNotEmpty
                ? productIds
                : null,
          );
      ref.read(predictionSelectionProvider.notifier).clear();
      if (ref.exists(purchaseInvoiceListControllerProvider)) {
        ref.read(purchaseInvoiceListControllerProvider.notifier).refresh();
      }
      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<int> recompute() async {
    state = const AsyncLoading();
    try {
      final count = await ref.read(predictionRepositoryProvider).recompute();
      if (ref.exists(restockPredictionListControllerProvider)) {
        ref.read(restockPredictionListControllerProvider.notifier).refresh();
      }
      if (ref.exists(allPredictionListControllerProvider)) {
        ref.read(allPredictionListControllerProvider.notifier).refresh();
      }
      if (ref.exists(vsActualControllerProvider)) {
        ref.read(vsActualControllerProvider.notifier).refresh();
      }
      ref.invalidate(predictionAccuracyProvider);
      state = const AsyncData(null);
      return count;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final predictionActionControllerProvider =
    NotifierProvider<PredictionActionController, AsyncValue<void>>(
      PredictionActionController.new,
    );

/// Provider detail prediksi produk (/predictions/{product}).
final predictionDetailProvider = FutureProvider.autoDispose
    .family<PredictionDetail, int>((ref, productId) async {
      return ref
          .watch(predictionRepositoryProvider)
          .getPredictionDetail(productId);
    });

/// State tab Prediksi vs Realisasi.
class VsActualState {
  final List<VsActualPoint> points;
  final int? productId;
  final int days;

  const VsActualState({
    this.points = const [],
    this.productId,
    this.days = 14,
  });
}

class VsActualController extends AsyncNotifier<VsActualState> {
  @override
  Future<VsActualState> build() async {
    return _fetch(productId: null, days: 14);
  }

  Future<VsActualState> _fetch({int? productId, required int days}) async {
    final points = await ref
        .read(predictionRepositoryProvider)
        .getVsActual(productId: productId, days: days);
    return VsActualState(points: points, productId: productId, days: days);
  }

  Future<void> setProduct(int? productId) async {
    final days = state.value?.days ?? 14;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(productId: productId, days: days));
  }

  Future<void> setDays(int days) async {
    final productId = state.value?.productId;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(productId: productId, days: days));
  }

  Future<void> refresh() async {
    final current = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(productId: current?.productId, days: current?.days ?? 14),
    );
  }
}

final vsActualControllerProvider =
    AsyncNotifierProvider<VsActualController, VsActualState>(
      VsActualController.new,
    );

/// Provider tab Akurasi model (/predictions/accuracy).
final predictionAccuracyProvider = FutureProvider.autoDispose<AccuracySummary>((
  ref,
) async {
  return ref.watch(predictionRepositoryProvider).getAccuracy();
});
