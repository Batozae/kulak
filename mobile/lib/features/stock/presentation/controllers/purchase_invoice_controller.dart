import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/presentation/controllers/product_controller.dart';
import '../../data/stock_repository_impl.dart';
import '../../domain/entities/purchase_invoice.dart';

/// State daftar faktur pembelian dengan filter status dan paginasi.
class PurchaseInvoiceListState {
  final List<PurchaseInvoice> invoices;
  final int currentPage;
  final int lastPage;
  final int total;
  final String? statusFilter;
  final bool isLoadingMore;

  const PurchaseInvoiceListState({
    this.invoices = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.statusFilter,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  PurchaseInvoiceListState copyWith({
    List<PurchaseInvoice>? invoices,
    int? currentPage,
    int? lastPage,
    int? total,
    String? statusFilter,
    bool clearStatusFilter = false,
    bool? isLoadingMore,
  }) {
    return PurchaseInvoiceListState(
      invoices: invoices ?? this.invoices,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Controller daftar dan aksi faktur pembelian (draft, ubah, hapus, terima barang).
class PurchaseInvoiceListController
    extends AsyncNotifier<PurchaseInvoiceListState> {
  @override
  Future<PurchaseInvoiceListState> build() async {
    return _fetch(page: 1, statusFilter: null);
  }

  Future<PurchaseInvoiceListState> _fetch({
    required int page,
    String? statusFilter,
  }) async {
    final res = await ref
        .read(stockRepositoryProvider)
        .getPurchaseInvoices(status: statusFilter, page: page);
    return PurchaseInvoiceListState(
      invoices: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      statusFilter: statusFilter,
    );
  }

  Future<void> filterStatus(String? status) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(page: 1, statusFilter: status));
  }

  Future<void> refresh() async {
    final currentStatus = state.value?.statusFilter;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(page: 1, statusFilter: currentStatus),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetch(
        page: current.currentPage + 1,
        statusFilter: current.statusFilter,
      );
      state = AsyncData(
        current.copyWith(
          invoices: [...current.invoices, ...next.invoices],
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

  Future<PurchaseInvoice> createInvoice({
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    final created = await ref
        .read(stockRepositoryProvider)
        .createPurchaseInvoice(
          supplierId: supplierId,
          invoiceDate: invoiceDate,
          referenceNo: referenceNo,
          items: items,
        );

    final current = state.value;
    if (current != null &&
        (current.statusFilter == null || current.statusFilter == 'draft')) {
      state = AsyncData(
        current.copyWith(
          invoices: [created, ...current.invoices],
          total: current.total + 1,
        ),
      );
    }
    return created;
  }

  Future<PurchaseInvoice> updateInvoice(
    int id, {
    required int supplierId,
    required String invoiceDate,
    String? referenceNo,
    required List<({int productId, int qty, int unitCost})> items,
  }) async {
    final updated = await ref
        .read(stockRepositoryProvider)
        .updatePurchaseInvoice(
          id,
          supplierId: supplierId,
          invoiceDate: invoiceDate,
          referenceNo: referenceNo,
          items: items,
        );

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          invoices: current.invoices
              .map((inv) => inv.id == id ? updated : inv)
              .toList(),
        ),
      );
    }
    return updated;
  }

  Future<void> deleteInvoice(int id) async {
    await ref.read(stockRepositoryProvider).deletePurchaseInvoice(id);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          invoices: current.invoices.where((inv) => inv.id != id).toList(),
          total: current.total > 0 ? current.total - 1 : 0,
        ),
      );
    }
  }

  /// Menerima barang (final) dan menyegarkan daftar produk katalog agar stok & avg_cost terbarui.
  Future<PurchaseInvoice> receiveInvoice(int id) async {
    final received = await ref
        .read(stockRepositoryProvider)
        .receivePurchaseInvoice(id);

    final current = state.value;
    if (current != null) {
      final updatedList = current.statusFilter == 'draft'
          ? current.invoices.where((inv) => inv.id != id).toList()
          : current.invoices
                .map((inv) => inv.id == id ? received : inv)
                .toList();
      state = AsyncData(current.copyWith(invoices: updatedList));
    }

    if (ref.exists(productControllerProvider)) {
      ref.read(productControllerProvider.notifier).refresh();
    }

    return received;
  }
}

final purchaseInvoiceListControllerProvider =
    AsyncNotifierProvider<
      PurchaseInvoiceListController,
      PurchaseInvoiceListState
    >(PurchaseInvoiceListController.new);

/// Provider detail faktur pembelian beserta daftar itemnya.
final purchaseInvoiceDetailProvider = FutureProvider.autoDispose
    .family<PurchaseInvoice, int>((ref, id) async {
      return ref.watch(stockRepositoryProvider).getPurchaseInvoiceDetail(id);
    });
