import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kulak/core/network/dio_client.dart';

import '../../data/shift_repository_impl.dart';
import '../../domain/entities/shift_entity.dart';

/// State untuk daftar shift pemilik usaha dengan filter dan paginasi.
class OwnerShiftListState {
  final List<ShiftEntity> shifts;
  final int? selectedUserId;
  final String? selectedStatus;
  final String? fromDate;
  final String? toDate;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool isLoadingMore;

  const OwnerShiftListState({
    this.shifts = const [],
    this.selectedUserId,
    this.selectedStatus,
    this.fromDate,
    this.toDate,
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  OwnerShiftListState copyWith({
    List<ShiftEntity>? shifts,
    int? selectedUserId,
    bool clearUser = false,
    String? selectedStatus,
    bool clearStatus = false,
    String? fromDate,
    bool clearFrom = false,
    String? toDate,
    bool clearTo = false,
    int? currentPage,
    int? lastPage,
    int? total,
    bool? isLoadingMore,
  }) {
    return OwnerShiftListState(
      shifts: shifts ?? this.shifts,
      selectedUserId: clearUser
          ? null
          : (selectedUserId ?? this.selectedUserId),
      selectedStatus: clearStatus
          ? null
          : (selectedStatus ?? this.selectedStatus),
      fromDate: clearFrom ? null : (fromDate ?? this.fromDate),
      toDate: clearTo ? null : (toDate ?? this.toDate),
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class OwnerShiftController extends AsyncNotifier<OwnerShiftListState> {
  @override
  Future<OwnerShiftListState> build() async {
    return _fetchShifts(page: 1);
  }

  Future<OwnerShiftListState> _fetchShifts({
    required int page,
    int? userId,
    String? status,
    String? from,
    String? to,
  }) async {
    final repo = ref.read(shiftRepositoryProvider);
    final result = await repo.getShifts(
      userId: userId,
      status: status,
      from: from,
      to: to,
      page: page,
      perPage: 15,
    );

    return OwnerShiftListState(
      shifts: result.items,
      selectedUserId: userId,
      selectedStatus: status,
      fromDate: from,
      toDate: to,
      currentPage: result.currentPage,
      lastPage: result.lastPage,
      total: result.total,
      isLoadingMore: false,
    );
  }

  /// Menerapkan filter kasir, status, dan rentang tanggal
  Future<void> applyFilter({
    int? userId,
    bool clearUser = false,
    String? status,
    bool clearStatus = false,
    String? from,
    bool clearFrom = false,
    String? to,
    bool clearTo = false,
  }) async {
    final current = state.value;
    final effectiveUserId = clearUser
        ? null
        : (userId ?? current?.selectedUserId);
    final effectiveStatus = clearStatus
        ? null
        : (status ?? current?.selectedStatus);
    final effectiveFrom = clearFrom ? null : (from ?? current?.fromDate);
    final effectiveTo = clearTo ? null : (to ?? current?.toDate);

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetchShifts(
        page: 1,
        userId: effectiveUserId,
        status: effectiveStatus,
        from: effectiveFrom,
        to: effectiveTo,
      ),
    );
  }

  /// Memuat ulang daftar shift
  Future<void> refresh() async {
    final current = state.value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetchShifts(
        page: 1,
        userId: current?.selectedUserId,
        status: current?.selectedStatus,
        from: current?.fromDate,
        to: current?.toDate,
      ),
    );
  }

  /// Memuat halaman berikutnya (paginasi)
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final repo = ref.read(shiftRepositoryProvider);
      final nextPage = current.currentPage + 1;
      final result = await repo.getShifts(
        userId: current.selectedUserId,
        status: current.selectedStatus,
        from: current.fromDate,
        to: current.toDate,
        page: nextPage,
        perPage: 15,
      );

      state = AsyncData(
        current.copyWith(
          shifts: [...current.shifts, ...result.items],
          currentPage: result.currentPage,
          lastPage: result.lastPage,
          total: result.total,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      state = AsyncError(e, st);
    }
  }

  /// Menutup paksa shift terbuka oleh pemilik usaha
  Future<ShiftEntity> forceCloseShift(
    int id, {
    required String closeNote,
    int? countedCash,
  }) async {
    final repo = ref.read(shiftRepositoryProvider);
    final updated = await repo.forceCloseShift(
      id,
      closeNote: closeNote,
      countedCash: countedCash,
    );

    // Perbarui entri dalam daftar jika ada
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          shifts: current.shifts.map((s) => s.id == id ? updated : s).toList(),
        ),
      );
    }

    return updated;
  }
}

final ownerShiftControllerProvider =
    AsyncNotifierProvider<OwnerShiftController, OwnerShiftListState>(
      OwnerShiftController.new,
    );

/// Provider daftar kasir untuk filter shift pemilik usaha
final cashiersListProvider =
    FutureProvider.autoDispose<List<({int id, String name, String? username})>>(
      (ref) async {
        final dio = ref.watch(dioProvider);
        final response = await dio.get('/cashiers');
        final data = response.data as Map<String, dynamic>;
        final list = data['data'] as List<dynamic>? ?? [];
        return list.map((item) {
          final m = item as Map<String, dynamic>;
          return (
            id: (m['id'] as num).toInt(),
            name: m['name'] as String? ?? 'Kasir #${m['id']}',
            username: m['username'] as String?,
          );
        }).toList();
      },
    );
