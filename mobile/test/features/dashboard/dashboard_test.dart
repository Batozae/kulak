import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/approval/data/approval_repository_impl.dart';
import 'package:kulak/features/approval/domain/entities/approval_request.dart';
import 'package:kulak/features/approval/domain/repositories/approval_repository.dart';
import 'package:kulak/features/approval/presentation/controllers/approval_controller.dart';
import 'package:kulak/features/prediction/data/prediction_repository_impl.dart';
import 'package:kulak/features/prediction/domain/entities/prediction.dart';
import 'package:kulak/features/prediction/domain/repositories/prediction_repository.dart';
import 'package:kulak/features/prediction/presentation/controllers/prediction_controller.dart';
import 'package:kulak/features/report/data/models/report_models.dart';
import 'package:kulak/features/report/data/report_api.dart';
import 'package:kulak/features/report/data/report_repository.dart';
import 'package:kulak/features/report/presentation/controllers/report_controller.dart';

class FakeDashboardReportRepository extends ReportRepository {
  FakeDashboardReportRepository() : super(ReportApi(Dio()));

  bool failTrend = false;

  @override
  Future<ReportSummaryModel> getSummary({
    required String from,
    required String to,
  }) async {
    return const ReportSummaryModel(
      grossSales: 250000,
      refundsTotal: 0,
      netSales: 250000,
      cogs: 150000,
      grossProfit: 100000,
      marginPct: 40.0,
      transactions: 5,
      voidedCount: 0,
      avgBasket: 50000,
      itemsSold: 10,
      discountTotal: 0,
      cashMethodAmount: 200000,
      qrisMethodAmount: 50000,
    );
  }

  @override
  Future<ReportComparisonModel> getComparison({
    required String from,
    required String to,
  }) async {
    return const ReportComparisonModel(
      deltas: [
        ComparisonDeltaModel(field: 'net_sales', abs: 50000, pct: 25.0),
        ComparisonDeltaModel(field: 'gross_profit', abs: 20000, pct: 25.0),
      ],
    );
  }

  @override
  Future<List<TrendPointModel>> getTrend({
    required String from,
    required String to,
    String granularity = 'day',
  }) async {
    if (failTrend) {
      throw const NetworkException('Koneksi tren terputus.');
    }
    return const [
      TrendPointModel(
        bucket: '2026-11-28',
        netSales: 250000,
        grossProfit: 100000,
        transactions: 5,
      ),
    ];
  }
}

class FakeDashboardPredictionRepository implements PredictionRepository {
  @override
  Future<({int currentPage, List<Prediction> items, int lastPage, int total})>
  getPredictions({
    bool? needsRestock,
    int? supplierId,
    String? abc,
    int page = 1,
  }) async {
    return (items: const <Prediction>[], currentPage: 1, lastPage: 1, total: 3);
  }

  @override
  Future<FromSuggestionsResult> createDraftsFromSuggestions({
    int? supplierId,
    List<int>? productIds,
  }) => throw UnimplementedError();

  @override
  Future<AccuracySummary> getAccuracy() => throw UnimplementedError();

  @override
  Future<PredictionDetail> getPredictionDetail(int productId) =>
      throw UnimplementedError();

  @override
  Future<List<VsActualPoint>> getVsActual({int? productId, int days = 14}) =>
      throw UnimplementedError();

  @override
  Future<int> recompute() => throw UnimplementedError();
}

class FakeDashboardApprovalRepository implements ApprovalRepository {
  @override
  Future<
    ({int currentPage, List<ApprovalRequest> items, int lastPage, int total})
  >
  getApprovals({String? status, int page = 1}) async {
    return (
      items: const <ApprovalRequest>[],
      currentPage: 1,
      lastPage: 1,
      total: 2,
    );
  }

  @override
  Future<ApprovalRequest> approve(int id, {String? note}) =>
      throw UnimplementedError();

  @override
  Future<ApprovalRequest> reject(int id, {required String note}) =>
      throw UnimplementedError();

  @override
  Future<ApprovalRequest> submitReturnRequest({
    required int saleId,
    required String type,
    required String reason,
    List<({int qty, int saleItemId})>? items,
  }) => throw UnimplementedError();
}

void main() {
  test('dasbor memuat tiap kartu dan satu sumber error tidak memengaruhi kartu lain', () async {
    final reportRepo = FakeDashboardReportRepository()..failTrend = true;
    final container = ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        reportRepositoryProvider.overrideWithValue(reportRepo),
        predictionRepositoryProvider.overrideWithValue(
          FakeDashboardPredictionRepository(),
        ),
        approvalRepositoryProvider.overrideWithValue(
          FakeDashboardApprovalRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    // 1. Kartu Penjualan & Laba Hari Ini berhasil
    final metrics = await container.read(todayMetricsProvider.future);
    expect(metrics.summary.netSales, 250000);
    expect(metrics.summary.grossProfit, 100000);
    expect(metrics.comparison.deltaFor('net_sales')?.pct, 25.0);

    // 2. Kartu Perlu Belanja berhasil
    final restock = await container.read(
      restockPredictionListControllerProvider.future,
    );
    expect(restock.total, 3);

    // 3. Kartu Persetujuan Menunggu berhasil
    final approvals = await container.read(
      approvalListControllerProvider.future,
    );
    expect(approvals.total, 2);

    final sub = container.listen(sevenDayTrendProvider, (_, _) {});
    addTearDown(sub.close);

    // 4. Grafik Tren gagal, namun kartu lain tetap sehat
    await expectLater(
      container.read(sevenDayTrendProvider.future),
      throwsA(isA<NetworkException>()),
    );
    expect(container.read(todayMetricsProvider).hasValue, isTrue);
    expect(
      container.read(restockPredictionListControllerProvider).hasValue,
      isTrue,
    );
    expect(container.read(approvalListControllerProvider).hasValue, isTrue);
  });
}
