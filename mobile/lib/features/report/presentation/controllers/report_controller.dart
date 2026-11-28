import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/report_models.dart';
import '../../data/report_repository.dart';

enum ReportDatePreset { sevenDays, thirtyDays, thisMonth, custom }

/// State rentang tanggal bersama untuk seluruh tab Laporan & Audit Log.
class ReportDateRangeState {
  final ReportDatePreset preset;
  final DateTime from;
  final DateTime to;

  const ReportDateRangeState({
    required this.preset,
    required this.from,
    required this.to,
  });

  String get fromStr => DateFormat('yyyy-MM-dd').format(from);
  String get toStr => DateFormat('yyyy-MM-dd').format(to);
  int get totalDays => to.difference(from).inDays + 1;
}

class ReportDateRangeController extends Notifier<ReportDateRangeState> {
  static const int maxRangeDays = 366;

  @override
  ReportDateRangeState build() {
    final today = _today();
    return ReportDateRangeState(
      preset: ReportDatePreset.thirtyDays,
      from: today.subtract(const Duration(days: 29)),
      to: today,
    );
  }

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void selectSevenDays() {
    final today = _today();
    state = ReportDateRangeState(
      preset: ReportDatePreset.sevenDays,
      from: today.subtract(const Duration(days: 6)),
      to: today,
    );
  }

  void selectThirtyDays() {
    final today = _today();
    state = ReportDateRangeState(
      preset: ReportDatePreset.thirtyDays,
      from: today.subtract(const Duration(days: 29)),
      to: today,
    );
  }

  void selectThisMonth() {
    final today = _today();
    state = ReportDateRangeState(
      preset: ReportDatePreset.thisMonth,
      from: DateTime(today.year, today.month, 1),
      to: today,
    );
  }

  /// Memilih rentang kustom. Mengembalikan pesan galat bila > 366 hari atau tidak valid.
  String? selectCustomRange(DateTime from, DateTime to) {
    final f = DateTime(from.year, from.month, from.day);
    final t = DateTime(to.year, to.month, to.day);
    if (f.isAfter(t)) {
      return 'Tanggal awal tidak boleh melebihi tanggal akhir.';
    }
    final days = t.difference(f).inDays + 1;
    if (days > maxRangeDays) {
      return 'Rentang tanggal maksimal $maxRangeDays hari.';
    }
    state = ReportDateRangeState(
      preset: ReportDatePreset.custom,
      from: f,
      to: t,
    );
    return null;
  }
}

final reportDateRangeProvider =
    NotifierProvider<ReportDateRangeController, ReportDateRangeState>(
      ReportDateRangeController.new,
    );

/// Ringkasan + perbandingan + penjualan per kategori (untuk tab Penjualan).
class SalesOverviewData {
  final ReportSummaryModel summary;
  final ReportComparisonModel comparison;
  final ByCategoryReportModel byCategory;

  const SalesOverviewData({
    required this.summary,
    required this.comparison,
    required this.byCategory,
  });
}

final salesOverviewProvider = FutureProvider.autoDispose<SalesOverviewData>((
  ref,
) async {
  final range = ref.watch(reportDateRangeProvider);
  final repo = ref.watch(reportRepositoryProvider);

  final results = await Future.wait([
    repo.getSummary(from: range.fromStr, to: range.toStr),
    repo.getComparison(from: range.fromStr, to: range.toStr),
    repo.getByCategory(from: range.fromStr, to: range.toStr),
  ]);

  return SalesOverviewData(
    summary: results[0] as ReportSummaryModel,
    comparison: results[1] as ReportComparisonModel,
    byCategory: results[2] as ByCategoryReportModel,
  );
});

class TrendGranularityNotifier extends Notifier<String> {
  @override
  String build() => 'day';

  void setGranularity(String value) => state = value;
}

final trendGranularityProvider =
    NotifierProvider<TrendGranularityNotifier, String>(
      TrendGranularityNotifier.new,
    );

final salesTrendProvider = FutureProvider.autoDispose<List<TrendPointModel>>((
  ref,
) async {
  final range = ref.watch(reportDateRangeProvider);
  final granularity = ref.watch(trendGranularityProvider);
  return ref
      .watch(reportRepositoryProvider)
      .getTrend(
        from: range.fromStr,
        to: range.toStr,
        granularity: granularity,
      );
});

class ProductsSortNotifier extends Notifier<String> {
  @override
  String build() => 'qty';

  void setSort(String sort) => state = sort;
}

final productsSortProvider = NotifierProvider<ProductsSortNotifier, String>(
  ProductsSortNotifier.new,
);

final productsSoldProvider = FutureProvider.autoDispose<List<ProductSoldModel>>(
  (ref) async {
    final range = ref.watch(reportDateRangeProvider);
    final sort = ref.watch(productsSortProvider);
    return ref
        .watch(reportRepositoryProvider)
        .getProductsSold(from: range.fromStr, to: range.toStr, sort: sort);
  },
);

final discountsReportProvider =
    FutureProvider.autoDispose<DiscountsReportModel>((ref) async {
      final range = ref.watch(reportDateRangeProvider);
      return ref
          .watch(reportRepositoryProvider)
          .getDiscounts(from: range.fromStr, to: range.toStr);
    });

class VoidsReportController extends AsyncNotifier<VoidsReportModel> {
  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  @override
  Future<VoidsReportModel> build() async {
    final range = ref.watch(reportDateRangeProvider);
    return ref
        .read(reportRepositoryProvider)
        .getVoids(from: range.fromStr, to: range.toStr, page: 1);
  }

  Future<void> refresh() async {
    final range = ref.read(reportDateRangeProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(reportRepositoryProvider)
          .getVoids(from: range.fromStr, to: range.toStr, page: 1),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _isLoadingMore) return;

    _isLoadingMore = true;
    try {
      final range = ref.read(reportDateRangeProvider);
      final next = await ref
          .read(reportRepositoryProvider)
          .getVoids(
            from: range.fromStr,
            to: range.toStr,
            page: current.currentPage + 1,
          );
      state = AsyncData(
        VoidsReportModel(
          items: [...current.items, ...next.items],
          currentPage: next.currentPage,
          lastPage: next.lastPage,
          total: next.total,
          totalCount: next.totalCount,
          totalAmount: next.totalAmount,
          rejectedCount: next.rejectedCount,
        ),
      );
    } finally {
      _isLoadingMore = false;
    }
  }
}

final voidsReportControllerProvider =
    AsyncNotifierProvider<VoidsReportController, VoidsReportModel>(
      VoidsReportController.new,
    );

final cashReportProvider = FutureProvider.autoDispose<CashReportModel>((
  ref,
) async {
  final range = ref.watch(reportDateRangeProvider);
  return ref
      .watch(reportRepositoryProvider)
      .getCash(from: range.fromStr, to: range.toStr);
});

class AuditLogState {
  final List<AuditLogModel> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final String? actionFilter;
  final int? userIdFilter;
  final bool isLoadingMore;

  const AuditLogState({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.actionFilter,
    this.userIdFilter,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;

  AuditLogState copyWith({
    List<AuditLogModel>? items,
    int? currentPage,
    int? lastPage,
    int? total,
    String? actionFilter,
    bool clearAction = false,
    int? userIdFilter,
    bool clearUserId = false,
    bool? isLoadingMore,
  }) {
    return AuditLogState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      actionFilter: clearAction ? null : (actionFilter ?? this.actionFilter),
      userIdFilter: clearUserId ? null : (userIdFilter ?? this.userIdFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class AuditLogController extends AsyncNotifier<AuditLogState> {
  @override
  Future<AuditLogState> build() async {
    final range = ref.watch(reportDateRangeProvider);
    final res = await ref
        .read(reportRepositoryProvider)
        .getAuditLogs(from: range.fromStr, to: range.toStr, page: 1);
    return AuditLogState(
      items: res.items,
      currentPage: res.currentPage,
      lastPage: res.lastPage,
      total: res.total,
    );
  }

  Future<void> setFilters({
    String? action,
    bool clearAction = false,
    int? userId,
    bool clearUserId = false,
  }) async {
    final current = state.value;
    final nextAction = clearAction ? null : (action ?? current?.actionFilter);
    final nextUser = clearUserId ? null : (userId ?? current?.userIdFilter);
    final range = ref.read(reportDateRangeProvider);

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(reportRepositoryProvider)
          .getAuditLogs(
            from: range.fromStr,
            to: range.toStr,
            action: nextAction,
            userId: nextUser,
            page: 1,
          );
      return AuditLogState(
        items: res.items,
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
        actionFilter: nextAction,
        userIdFilter: nextUser,
      );
    });
  }

  Future<void> refresh() async {
    final current = state.value;
    final range = ref.read(reportDateRangeProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(reportRepositoryProvider)
          .getAuditLogs(
            from: range.fromStr,
            to: range.toStr,
            action: current?.actionFilter,
            userId: current?.userIdFilter,
            page: 1,
          );
      return AuditLogState(
        items: res.items,
        currentPage: res.currentPage,
        lastPage: res.lastPage,
        total: res.total,
        actionFilter: current?.actionFilter,
        userIdFilter: current?.userIdFilter,
      );
    });
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final range = ref.read(reportDateRangeProvider);
      final next = await ref
          .read(reportRepositoryProvider)
          .getAuditLogs(
            from: range.fromStr,
            to: range.toStr,
            action: current.actionFilter,
            userId: current.userIdFilter,
            page: current.currentPage + 1,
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

final auditLogControllerProvider =
    AsyncNotifierProvider<AuditLogController, AuditLogState>(
      AuditLogController.new,
    );

/// Data penjualan & perbandingan hari ini (perangkat) untuk Dasbor Pemilik.
/// Catatan: tanggal memakai waktu perangkat (Y-m-d), sedangkan server menafsirkan batas hari dalam Asia/Jakarta.
class TodayMetricsData {
  final ReportSummaryModel summary;
  final ReportComparisonModel comparison;

  const TodayMetricsData({
    required this.summary,
    required this.comparison,
  });
}

final todayMetricsProvider = FutureProvider.autoDispose<TodayMetricsData>((
  ref,
) async {
  final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final repo = ref.watch(reportRepositoryProvider);

  final results = await Future.wait([
    repo.getSummary(from: todayStr, to: todayStr),
    repo.getComparison(from: todayStr, to: todayStr),
  ]);

  return TodayMetricsData(
    summary: results[0] as ReportSummaryModel,
    comparison: results[1] as ReportComparisonModel,
  );
});

/// Tren penjualan 7 hari terakhir (granularity=day) untuk Dasbor Pemilik.
/// Catatan: tanggal memakai waktu perangkat (Y-m-d); server memakai Asia/Jakarta.
final sevenDayTrendProvider = FutureProvider.autoDispose<List<TrendPointModel>>(
  (ref) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sevenDaysAgo = today.subtract(const Duration(days: 6));
    final fmt = DateFormat('yyyy-MM-dd');

    return ref
        .watch(reportRepositoryProvider)
        .getTrend(
          from: fmt.format(sevenDaysAgo),
          to: fmt.format(today),
          granularity: 'day',
        );
  },
);
