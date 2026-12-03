import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../report/presentation/controllers/report_controller.dart';
import '../../data/catalog_repository.dart';
import '../../data/models/customer_report_model.dart';

/// Rentang tanggal laporan pelanggan (maks 366 hari, memakai ulang logika fitur Report).
final customerReportDateRangeProvider =
    NotifierProvider<ReportDateRangeController, ReportDateRangeState>(
      ReportDateRangeController.new,
    );

/// Pilihan urutan laporan pelanggan: 'spend' atau 'transactions'.
class CustomerReportSortController extends Notifier<String> {
  @override
  String build() => 'spend';

  void setSort(String sort) {
    if (sort == 'spend' || sort == 'transactions') {
      state = sort;
    }
  }
}

final customerReportSortProvider =
    NotifierProvider<CustomerReportSortController, String>(
      CustomerReportSortController.new,
    );

/// Provider laporan pelanggan dari GET /reports/customers.
final customerReportProvider = FutureProvider<CustomersReportModel>((ref) {
  final range = ref.watch(customerReportDateRangeProvider);
  final sort = ref.watch(customerReportSortProvider);
  return ref
      .read(catalogRepositoryProvider)
      .getCustomersReport(from: range.fromStr, to: range.toStr, sort: sort);
});
