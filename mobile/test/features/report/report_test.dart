import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/features/report/data/models/report_models.dart';
import 'package:kulak/features/report/data/report_api.dart';
import 'package:kulak/features/report/data/report_repository.dart';
import 'package:kulak/features/report/presentation/controllers/report_controller.dart';

class FakeReportRepository extends ReportRepository {
  FakeReportRepository() : super(ReportApi(Dio()));

  final List<(String, String)> summaryCalls = [];

  @override
  Future<ReportSummaryModel> getSummary({
    required String from,
    required String to,
  }) async {
    summaryCalls.add((from, to));
    return const ReportSummaryModel(
      grossSales: 500000,
      refundsTotal: 50000,
      netSales: 450000,
      cogs: 300000,
      grossProfit: 150000,
      marginPct: 33.33,
      transactions: 10,
      voidedCount: 1,
      avgBasket: 45000,
      itemsSold: 25,
      discountTotal: 10000,
      cashMethodAmount: 300000,
      qrisMethodAmount: 150000,
    );
  }

  @override
  Future<ReportComparisonModel> getComparison({
    required String from,
    required String to,
  }) async {
    return const ReportComparisonModel();
  }

  @override
  Future<ByCategoryReportModel> getByCategory({
    required String from,
    required String to,
  }) async {
    return const ByCategoryReportModel();
  }
}

void main() {
  test('parsing ReportSummaryModel, ReportComparisonModel, dan AuditLogModel dari JSON', () {
    final summaryJson = {
      'gross_sales': 1000000,
      'refunds_total': 100000,
      'net_sales': 900000,
      'cogs': 600000,
      'gross_profit': 300000,
      'margin_pct': 33.33,
      'transactions': 20,
      'voided_count': 1,
      'avg_basket': 45000,
      'items_sold': 40,
      'discount_total': 25000,
      'by_method': {'cash': 600000, 'qris': 300000},
    };

    final summary = ReportSummaryModel.fromJson(summaryJson);
    expect(summary.netSales, 900000);
    expect(summary.grossProfit, 300000);
    expect(summary.marginPct, 33.33);
    expect(summary.cashMethodAmount, 600000);
    expect(summary.qrisMethodAmount, 300000);

    final comparisonJson = {
      'delta': [
        {'field': 'net_sales', 'abs': 100000, 'pct': 12.5},
        {'field': 'transactions', 'abs': -2, 'pct': -9.09},
      ],
    };

    final comparison = ReportComparisonModel.fromJson(comparisonJson);
    expect(comparison.deltaFor('net_sales')?.pct, 12.5);
    expect(comparison.deltaFor('transactions')?.abs, -2);

    final auditJson = {
      'id': 42,
      'action': 'product.price_update',
      'user': {'id': 1, 'name': 'Pemilik'},
      'subject_type': 'Product',
      'subject_id': 7,
      'before': {'sell_price': 10000},
      'after': {'sell_price': 12000},
      'created_at': '2026-11-28T03:00:00Z',
    };

    final audit = AuditLogModel.fromJson(auditJson);
    expect(audit.id, 42);
    expect(audit.action, 'product.price_update');
    expect(audit.userName, 'Pemilik');
    expect(audit.before?['sell_price'], 10000);
    expect(audit.after?['sell_price'], 12000);
  });

  test(
    'filter rentang tanggal memicu muat ulang dan menolak >366 hari',
    () async {
      final repo = FakeReportRepository();
      final container = ProviderContainer(
        overrides: [reportRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Muat awal (default 30 hari)
      await container.read(salesOverviewProvider.future);
      expect(repo.summaryCalls.length, 1);

      // Ubah ke 7 hari -> memicu muat ulang otomatis
      container.read(reportDateRangeProvider.notifier).selectSevenDays();
      await container.read(salesOverviewProvider.future);
      expect(repo.summaryCalls.length, 2);

      // Tolak rentang > 366 hari
      final err = container
          .read(reportDateRangeProvider.notifier)
          .selectCustomRange(DateTime(2025, 1, 1), DateTime(2026, 2, 1));
      expect(err, isNotNull);
      expect(err, contains('366'));
      expect(
        container.read(reportDateRangeProvider).preset,
        ReportDatePreset.sevenDays,
      );
    },
  );
}
