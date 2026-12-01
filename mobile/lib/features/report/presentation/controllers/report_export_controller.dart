import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/report_repository.dart';
import '../utils/export_file_handler.dart';
import 'report_controller.dart';

/// Controller ekspor laporan PDF/CSV untuk tab Penjualan dan Produk.
class ReportExportController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> exportSummary(String format) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();

    final range = ref.read(reportDateRangeProvider);
    final fallback =
        'laporan-penjualan_${range.fromStr}_${range.toStr}.$format';

    try {
      final res = await ref
          .read(reportRepositoryProvider)
          .exportSummary(
            format: format,
            from: range.fromStr,
            to: range.toStr,
          );
      final filename = extractFilenameFromDisposition(
        res.contentDisposition,
        fallback,
      );
      if (format == 'pdf') {
        await openExportPdfBytes(res.bytes, filename);
      } else {
        await downloadExportCsvBytes(res.bytes, filename);
      }
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> exportProductsSold(String format) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();

    final range = ref.read(reportDateRangeProvider);
    final sort = ref.read(productsSortProvider);
    final fallback =
        'laporan-produk-terjual_${range.fromStr}_${range.toStr}.$format';

    try {
      final res = await ref
          .read(reportRepositoryProvider)
          .exportProductsSold(
            format: format,
            from: range.fromStr,
            to: range.toStr,
            sort: sort,
          );
      final filename = extractFilenameFromDisposition(
        res.contentDisposition,
        fallback,
      );
      if (format == 'pdf') {
        await openExportPdfBytes(res.bytes, filename);
      } else {
        await downloadExportCsvBytes(res.bytes, filename);
      }
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  void clearError() {
    if (state.hasError) {
      state = const AsyncData(null);
    }
  }
}

final reportExportControllerProvider =
    NotifierProvider<ReportExportController, AsyncValue<void>>(
      ReportExportController.new,
    );
