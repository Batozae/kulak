import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../catalog/presentation/controllers/product_controller.dart';
import '../../../transaction/presentation/controllers/sales_history_controller.dart';
import '../../data/approval_repository_impl.dart';
import '../../domain/entities/approval_request.dart';

/// Controller pengajuan void/refund oleh Kasir.
class ReturnRequestController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<ApprovalRequest> submit({
    required int saleId,
    required String type,
    required String reason,
    List<({int saleItemId, int qty})>? items,
  }) async {
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(approvalRepositoryProvider)
          .submitReturnRequest(
            saleId: saleId,
            type: type,
            reason: reason,
            items: items,
          );
      if (ref.exists(salesHistoryControllerProvider)) {
        ref.read(salesHistoryControllerProvider.notifier).refresh();
      }
      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final returnRequestControllerProvider =
    NotifierProvider<ReturnRequestController, AsyncValue<void>>(
      ReturnRequestController.new,
    );

/// State daftar persetujuan void/refund untuk Pemilik.
class ApprovalListState {
  final List<ApprovalRequest> approvals;
  final int currentPage;
  final int lastPage;
  final int total;
  final int pendingCount;
  final String? statusFilter;
  final bool isLoadingMore;

  const ApprovalListState({
    this.approvals = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.pendingCount = 0,
    this.statusFilter = 'pending',
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  ApprovalListState copyWith({
    List<ApprovalRequest>? approvals,
    int? currentPage,
    int? lastPage,
    int? total,
    int? pendingCount,
    String? statusFilter,
    bool clearStatusFilter = false,
    bool? isLoadingMore,
  }) {
    return ApprovalListState(
      approvals: approvals ?? this.approvals,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      pendingCount: pendingCount ?? this.pendingCount,
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Controller daftar dan keputusan persetujuan void/refund untuk Pemilik.
class ApprovalListController extends AsyncNotifier<ApprovalListState> {
  @override
  Future<ApprovalListState> build() async {
    return _fetch(page: 1, statusFilter: 'pending');
  }

  Future<ApprovalListState> _fetch({
    required int page,
    String? statusFilter,
  }) async {
    final repo = ref.read(approvalRepositoryProvider);
    final res = await repo.getApprovals(status: statusFilter, page: page);
    final pendingTotal = statusFilter == 'pending'
        ? res.total
        : (await repo.getApprovals(status: 'pending', page: 1)).total;
    return ApprovalListState(
      approvals: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
      pendingCount: pendingTotal,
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
          approvals: [...current.approvals, ...next.approvals],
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

  /// Menyetujui pengajuan void/refund (catatan opsional) lalu menyegarkan riwayat transaksi & produk.
  Future<ApprovalRequest> approve(int id, {String? note}) async {
    final decided = await ref
        .read(approvalRepositoryProvider)
        .approve(id, note: note);

    _applyDecision(decided);

    if (ref.exists(salesHistoryControllerProvider)) {
      ref.read(salesHistoryControllerProvider.notifier).refresh();
    }
    if (ref.exists(productControllerProvider)) {
      ref.read(productControllerProvider.notifier).refresh();
    }

    return decided;
  }

  /// Menolak pengajuan void/refund (catatan wajib).
  Future<ApprovalRequest> reject(int id, {required String note}) async {
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException(
        message: 'Catatan penolakan wajib diisi.',
        fieldErrors: {
          'note': ['Catatan penolakan wajib diisi.'],
        },
      );
    }

    final decided = await ref
        .read(approvalRepositoryProvider)
        .reject(id, note: trimmed);

    _applyDecision(decided);

    if (ref.exists(salesHistoryControllerProvider)) {
      ref.read(salesHistoryControllerProvider.notifier).refresh();
    }

    return decided;
  }

  void _applyDecision(ApprovalRequest decided) {
    final current = state.value;
    if (current == null) return;

    final wasPending = current.approvals.any(
      (a) => a.id == decided.id && a.isPending,
    );
    final updatedPendingCount = wasPending && current.pendingCount > 0
        ? current.pendingCount - 1
        : current.pendingCount;
    final updatedTotal =
        current.statusFilter == 'pending' && wasPending && current.total > 0
        ? current.total - 1
        : current.total;

    final updatedList = current.statusFilter == 'pending'
        ? current.approvals.where((a) => a.id != decided.id).toList()
        : current.approvals
              .map((a) => a.id == decided.id ? decided : a)
              .toList();

    state = AsyncData(
      current.copyWith(
        approvals: updatedList,
        total: updatedTotal,
        pendingCount: updatedPendingCount,
      ),
    );
  }
}

final approvalListControllerProvider =
    AsyncNotifierProvider<ApprovalListController, ApprovalListState>(
      ApprovalListController.new,
    );
