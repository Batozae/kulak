import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/network/api_exception.dart';
import 'package:kulak/features/report/data/report_api.dart';
import 'package:kulak/features/report/data/report_repository.dart';
import 'package:kulak/features/report/presentation/controllers/report_controller.dart';
import 'package:kulak/features/report/presentation/controllers/report_export_controller.dart';

class FakeReportExportRepository extends ReportRepository {
  FakeReportExportRepository() : super(ReportApi(Dio()));

  bool shouldFail = false;
  String? lastFormat;
  String? lastFrom;
  String? lastTo;
  String? lastSort;

  @override
  Future<({List<int> bytes, String? contentDisposition})> exportSummary({
    required String format,
    required String from,
    required String to,
  }) async {
    lastFormat = format;
    lastFrom = from;
    lastTo = to;
    if (shouldFail) {
      throw const NetworkException('Gagal mengunduh laporan.');
    }
    return (
      bytes: [1, 2, 3],
      contentDisposition:
          'attachment; filename="laporan-penjualan_${from}_$to.$format"',
    );
  }

  @override
  Future<({List<int> bytes, String? contentDisposition})> exportProductsSold({
    required String format,
    required String from,
    required String to,
    required String sort,
  }) async {
    lastFormat = format;
    lastFrom = from;
    lastTo = to;
    lastSort = sort;
    if (shouldFail) {
      throw const NetworkException('Gagal mengunduh produk terjual.');
    }
    return (
      bytes: [4, 5, 6],
      contentDisposition:
          'attachment; filename="laporan-produk-terjual_${from}_$to.$format"',
    );
  }
}

void main() {
  test('ReportExportController memanggil API dengan param rentang dan sort yang benar', () async {
    final repo = FakeReportExportRepository();
    final container = ProviderContainer(
      overrides: [reportRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    container
        .read(reportDateRangeProvider.notifier)
        .selectCustomRange(DateTime(2026, 11, 1), DateTime(2026, 11, 15));
    container.read(productsSortProvider.notifier).setSort('profit');

    final notifier = container.read(reportExportControllerProvider.notifier);

    final okSummary = await notifier.exportSummary('pdf');
    expect(okSummary, isTrue);
    expect(repo.lastFormat, 'pdf');
    expect(repo.lastFrom, '2026-11-01');
    expect(repo.lastTo, '2026-11-15');
    expect(container.read(reportExportControllerProvider).hasError, isFalse);

    final okProd = await notifier.exportProductsSold('csv');
    expect(okProd, isTrue);
    expect(repo.lastFormat, 'csv');
    expect(repo.lastFrom, '2026-11-01');
    expect(repo.lastTo, '2026-11-15');
    expect(repo.lastSort, 'profit');
    expect(container.read(reportExportControllerProvider).hasError, isFalse);
  });

  test('ReportExportController memunculkan error state dan tombol aktif kembali saat gagal', () async {
    final repo = FakeReportExportRepository()..shouldFail = true;
    final container = ProviderContainer(
      overrides: [reportRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final ok = await container
        .read(reportExportControllerProvider.notifier)
        .exportSummary('pdf');

    expect(ok, isFalse);
    final state = container.read(reportExportControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.isLoading, isFalse);
    expect(state.error, isA<NetworkException>());
  });
}
