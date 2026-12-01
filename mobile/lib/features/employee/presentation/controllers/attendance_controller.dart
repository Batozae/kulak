import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../report/presentation/controllers/report_controller.dart';
import '../../data/employee_repository.dart';
import '../../data/models/employee_models.dart';

/// Filter rentang tanggal bersama untuk tab Absensi & Upah/Komisi pemilik.
final employeeDateRangeProvider =
    NotifierProvider<ReportDateRangeController, ReportDateRangeState>(
      ReportDateRangeController.new,
    );

/// Filter kasir opsional (`null` = semua kasir) untuk tab Absensi & Upah/Komisi.
class AttendanceUserFilterController extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? userId) {
    state = userId;
  }
}

final employeeAttendanceFilterUserProvider =
    NotifierProvider<AttendanceUserFilterController, int?>(
      AttendanceUserFilterController.new,
    );

/// State halaman Absensi kasir.
class CashierAttendanceState {
  final List<AttendanceModel> history;
  final int currentPage;
  final int lastPage;
  final bool isSubmitting;
  final bool isLoadingMore;
  final String? actionError;

  const CashierAttendanceState({
    this.history = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.isSubmitting = false,
    this.isLoadingMore = false,
    this.actionError,
  });

  AttendanceModel? get openAttendance {
    for (final item in history) {
      if (item.isOpen) return item;
    }
    return null;
  }

  bool get hasMore => currentPage < lastPage;

  CashierAttendanceState copyWith({
    List<AttendanceModel>? history,
    int? currentPage,
    int? lastPage,
    bool? isSubmitting,
    bool? isLoadingMore,
    String? actionError,
    bool clearActionError = false,
  }) {
    return CashierAttendanceState(
      history: history ?? this.history,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }
}

class CashierAttendanceController
    extends AsyncNotifier<CashierAttendanceState> {
  @override
  Future<CashierAttendanceState> build() async {
    final page = await ref
        .read(employeeRepositoryProvider)
        .getAttendances(page: 1);
    return CashierAttendanceState(
      history: page.items,
      currentPage: page.currentPage,
      lastPage: page.lastPage,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final page = await ref
          .read(employeeRepositoryProvider)
          .getAttendances(page: 1);
      return CashierAttendanceState(
        history: page.items,
        currentPage: page.currentPage,
        lastPage: page.lastPage,
      );
    });
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final nextPage = await ref
          .read(employeeRepositoryProvider)
          .getAttendances(page: current.currentPage + 1);
      state = AsyncData(
        current.copyWith(
          history: [...current.history, ...nextPage.items],
          currentPage: nextPage.currentPage,
          lastPage: nextPage.lastPage,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, actionError: e.message),
      );
    }
  }

  /// Absen masuk. Mengembalikan `null` bila sukses, atau pesan galat yang jelas.
  Future<String?> clockIn({String? note}) async {
    final current = state.value ?? const CashierAttendanceState();
    state = AsyncData(
      current.copyWith(isSubmitting: true, clearActionError: true),
    );

    try {
      final created = await ref
          .read(employeeRepositoryProvider)
          .clockIn(note: note);
      final updatedHistory = [
        created,
        ...current.history.where((e) => e.id != created.id),
      ];
      state = AsyncData(
        current.copyWith(
          history: updatedHistory,
          isSubmitting: false,
          clearActionError: true,
        ),
      );
      return null;
    } on ApiException catch (e) {
      final msg = _mapConflictMessage(
        e,
        fallbackConflict: 'Anda sudah absen masuk dan belum absen pulang.',
      );
      state = AsyncData(
        current.copyWith(isSubmitting: false, actionError: msg),
      );
      return msg;
    } catch (e) {
      final msg = 'Gagal melakukan absen masuk: $e';
      state = AsyncData(
        current.copyWith(isSubmitting: false, actionError: msg),
      );
      return msg;
    }
  }

  /// Absen pulang. Mengembalikan `null` bila sukses, atau pesan galat yang jelas.
  Future<String?> clockOut() async {
    final current = state.value ?? const CashierAttendanceState();
    state = AsyncData(
      current.copyWith(isSubmitting: true, clearActionError: true),
    );

    try {
      final updated = await ref.read(employeeRepositoryProvider).clockOut();
      final updatedHistory = current.history.any((e) => e.id == updated.id)
          ? current.history
                .map((e) => e.id == updated.id ? updated : e)
                .toList()
          : [updated, ...current.history];
      state = AsyncData(
        current.copyWith(
          history: updatedHistory,
          isSubmitting: false,
          clearActionError: true,
        ),
      );
      return null;
    } on ApiException catch (e) {
      final msg = _mapConflictMessage(
        e,
        fallbackConflict: 'Tidak ada absensi terbuka untuk diakhiri.',
      );
      state = AsyncData(
        current.copyWith(isSubmitting: false, actionError: msg),
      );
      return msg;
    } catch (e) {
      final msg = 'Gagal melakukan absen pulang: $e';
      state = AsyncData(
        current.copyWith(isSubmitting: false, actionError: msg),
      );
      return msg;
    }
  }

  String _mapConflictMessage(
    ApiException e, {
    required String fallbackConflict,
  }) {
    if (e.message == '409') {
      return e.message.trim().isNotEmpty ? e.message : fallbackConflict;
    }
    return e.message;
  }
}

final cashierAttendanceControllerProvider =
    AsyncNotifierProvider<CashierAttendanceController, CashierAttendanceState>(
      CashierAttendanceController.new,
    );

/// State tab Absensi pemilik: ringkasan per kasir + daftar log absensi.
class OwnerAttendanceState {
  final List<AttendanceReportItemModel> summary;
  final List<AttendanceModel> records;
  final int currentPage;
  final int lastPage;
  final bool isLoadingMore;

  const OwnerAttendanceState({
    this.summary = const [],
    this.records = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  OwnerAttendanceState copyWith({
    List<AttendanceReportItemModel>? summary,
    List<AttendanceModel>? records,
    int? currentPage,
    int? lastPage,
    bool? isLoadingMore,
  }) {
    return OwnerAttendanceState(
      summary: summary ?? this.summary,
      records: records ?? this.records,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class OwnerAttendanceController extends AsyncNotifier<OwnerAttendanceState> {
  @override
  Future<OwnerAttendanceState> build() async {
    final range = ref.watch(employeeDateRangeProvider);
    final userId = ref.watch(employeeAttendanceFilterUserProvider);
    return _fetch(from: range.fromStr, to: range.toStr, userId: userId);
  }

  Future<OwnerAttendanceState> _fetch({
    required String from,
    required String to,
    required int? userId,
  }) async {
    final repo = ref.read(employeeRepositoryProvider);
    final results = await Future.wait<dynamic>([
      repo.getAttendanceReport(from: from, to: to, userId: userId),
      repo.getAttendances(from: from, to: to, userId: userId, page: 1),
    ]);
    final summary = results[0] as List<AttendanceReportItemModel>;
    final page = results[1] as AttendancePageModel;
    return OwnerAttendanceState(
      summary: summary,
      records: page.items,
      currentPage: page.currentPage,
      lastPage: page.lastPage,
    );
  }

  Future<void> refresh() async {
    final range = ref.read(employeeDateRangeProvider);
    final userId = ref.read(employeeAttendanceFilterUserProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(from: range.fromStr, to: range.toStr, userId: userId),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    final range = ref.read(employeeDateRangeProvider);
    final userId = ref.read(employeeAttendanceFilterUserProvider);
    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await ref
          .read(employeeRepositoryProvider)
          .getAttendances(
            from: range.fromStr,
            to: range.toStr,
            userId: userId,
            page: current.currentPage + 1,
          );
      state = AsyncData(
        current.copyWith(
          records: [...current.records, ...next.items],
          currentPage: next.currentPage,
          lastPage: next.lastPage,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }
}

final ownerAttendanceControllerProvider =
    AsyncNotifierProvider<OwnerAttendanceController, OwnerAttendanceState>(
      OwnerAttendanceController.new,
    );

/// Provider laporan upah & komisi pemilik sesuai rentang tanggal & filter kasir.
final ownerCommissionsProvider = FutureProvider<CommissionsReportModel>((ref) {
  final range = ref.watch(employeeDateRangeProvider);
  final userId = ref.watch(employeeAttendanceFilterUserProvider);
  return ref
      .read(employeeRepositoryProvider)
      .getCommissionsReport(
        from: range.fromStr,
        to: range.toStr,
        userId: userId,
      );
});
