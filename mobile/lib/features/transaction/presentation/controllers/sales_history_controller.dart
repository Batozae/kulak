import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/transaction_repository_impl.dart';
import '../../domain/entities/sale.dart';

/// State daftar riwayat transaksi dengan filter tanggal dan paginasi.
class SalesHistoryState {
  final List<Sale> sales;
  final int currentPage;
  final int lastPage;
  final int total;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? statusFilter;
  final bool isLoadingMore;

  const SalesHistoryState({
    this.sales = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.fromDate,
    this.toDate,
    this.statusFilter,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  SalesHistoryState copyWith({
    List<Sale>? sales,
    int? currentPage,
    int? lastPage,
    int? total,
    DateTime? fromDate,
    bool clearFromDate = false,
    DateTime? toDate,
    bool clearToDate = false,
    String? statusFilter,
    bool clearStatusFilter = false,
    bool? isLoadingMore,
  }) {
    return SalesHistoryState(
      sales: sales ?? this.sales,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      fromDate: clearFromDate ? null : (fromDate ?? this.fromDate),
      toDate: clearToDate ? null : (toDate ?? this.toDate),
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Controller riwayat transaksi (dipakai oleh Kasir "Transaksi Saya" dan Pemilik).
class SalesHistoryController extends AsyncNotifier<SalesHistoryState> {
  static String _formatApiDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  @override
  Future<SalesHistoryState> build() async {
    final today = DateTime.now();
    return _fetch(
      page: 1,
      fromDate: today,
      toDate: today,
      statusFilter: null,
    );
  }

  Future<SalesHistoryState> _fetch({
    required int page,
    DateTime? fromDate,
    DateTime? toDate,
    String? statusFilter,
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    final res = await repo.getSales(
      page: page,
      from: fromDate != null ? _formatApiDate(fromDate) : null,
      to: toDate != null ? _formatApiDate(toDate) : null,
      status: statusFilter,
    );

    return SalesHistoryState(
      sales: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      fromDate: fromDate,
      toDate: toDate,
      statusFilter: statusFilter,
    );
  }

  Future<void> setDateRange(DateTime? from, DateTime? to) async {
    final currentStatus = state.value?.statusFilter;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        fromDate: from,
        toDate: to,
        statusFilter: currentStatus,
      ),
    );
  }

  Future<void> setStatusFilter(String? status) async {
    final current = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        fromDate: current?.fromDate,
        toDate: current?.toDate,
        statusFilter: status,
      ),
    );
  }

  Future<void> refresh() async {
    final current = state.value;
    final today = DateTime.now();
    final from = current != null ? current.fromDate : today;
    final to = current != null ? current.toDate : today;
    final status = current?.statusFilter;

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        page: 1,
        fromDate: from,
        toDate: to,
        statusFilter: status,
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
        fromDate: current.fromDate,
        toDate: current.toDate,
        statusFilter: current.statusFilter,
      );
      state = AsyncData(
        current.copyWith(
          sales: [...current.sales, ...next.sales],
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

final salesHistoryControllerProvider =
    AsyncNotifierProvider<SalesHistoryController, SalesHistoryState>(
      SalesHistoryController.new,
    );

/// Controller daftar transaksi tertunda (status=pending) untuk seluruh bisnis.
class PendingSalesController extends AsyncNotifier<List<Sale>> {
  @override
  Future<List<Sale>> build() async {
    final res = await ref
        .read(transactionRepositoryProvider)
        .getSales(status: 'pending', page: 1);
    return res.items;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(transactionRepositoryProvider)
          .getSales(status: 'pending', page: 1);
      return res.items;
    });
  }

  Future<void> cancelPendingSale(int saleId) async {
    await ref.read(transactionRepositoryProvider).cancelSale(saleId);
    final current = state.value ?? const [];
    state = AsyncData(current.where((s) => s.id != saleId).toList());
    if (ref.exists(salesHistoryControllerProvider)) {
      ref.read(salesHistoryControllerProvider.notifier).refresh();
    }
  }

  void markPaid(int saleId) {
    final current = state.value ?? const [];
    state = AsyncData(current.where((s) => s.id != saleId).toList());
    if (ref.exists(salesHistoryControllerProvider)) {
      ref.read(salesHistoryControllerProvider.notifier).refresh();
    }
  }
}

final pendingSalesControllerProvider =
    AsyncNotifierProvider<PendingSalesController, List<Sale>>(
      PendingSalesController.new,
    );
