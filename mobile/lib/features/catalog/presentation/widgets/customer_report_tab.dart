import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../report/presentation/controllers/report_controller.dart';
import '../controllers/customer_report_controller.dart';

/// Tab Laporan Pelanggan (/customers -> tab Laporan) khusus Pemilik.
class CustomerReportTab extends ConsumerWidget {
  const CustomerReportTab({super.key});

  Future<void> _pickCustomRange(
    BuildContext context,
    WidgetRef ref,
    ReportDateRangeState current,
  ) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: current.from, end: current.to),
    );
    if (picked == null || !context.mounted) return;

    final err = ref
        .read(customerReportDateRangeProvider.notifier)
        .selectCustomRange(picked.start, picked.end);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(customerReportDateRangeProvider);
    final rangeNotifier = ref.read(customerReportDateRangeProvider.notifier);
    final sort = ref.watch(customerReportSortProvider);
    final reportAsync = ref.watch(customerReportProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.outline)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: '7 Hari',
                      selected: range.preset == ReportDatePreset.sevenDays,
                      onTap: rangeNotifier.selectSevenDays,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _FilterChip(
                      label: '30 Hari',
                      selected: range.preset == ReportDatePreset.thirtyDays,
                      onTap: rangeNotifier.selectThirtyDays,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _FilterChip(
                      label: 'Bulan Ini',
                      selected: range.preset == ReportDatePreset.thisMonth,
                      onTap: rangeNotifier.selectThisMonth,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _FilterChip(
                      label: range.preset == ReportDatePreset.custom
                          ? '${formatDate(range.from)} - ${formatDate(range.to)}'
                          : 'Kustom',
                      selected: range.preset == ReportDatePreset.custom,
                      onTap: () => _pickCustomRange(context, ref, range),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Text('Urutkan:', style: AppTextStyles.caption),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChip(
                    label: 'Total belanja',
                    selected: sort == 'spend',
                    onTap: () => ref
                        .read(customerReportSortProvider.notifier)
                        .setSort('spend'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _FilterChip(
                    label: 'Jumlah transaksi',
                    selected: sort == 'transactions',
                    onTap: () => ref
                        .read(customerReportSortProvider.notifier)
                        .setSort('transactions'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: reportAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat laporan pelanggan...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat laporan pelanggan.',
              onRetry: () => ref.invalidate(customerReportProvider),
            ),
            data: (report) {
              if (report.items.isEmpty) {
                return const StateView.empty(
                  icon: Icons.people_outline,
                  message:
                      'Belum ada transaksi pelanggan pada rentang tanggal ini.',
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(customerReportProvider);
                  await ref.read(customerReportProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    KCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pelanggan baru',
                                  style: AppTextStyles.caption,
                                ),
                                Text(
                                  '${report.summary.newCustomers}',
                                  style: AppTextStyles.sectionTitle,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'Transaksi pelanggan',
                                  style: AppTextStyles.caption,
                                ),
                                Text(
                                  '${report.summary.customerTransactions} (${report.summary.customerTransactionsPct.toStringAsFixed(1)}%)',
                                  style: AppTextStyles.bodyBold,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final row in report.items) ...[
                      KCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(row.name, style: AppTextStyles.bodyBold),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${row.phone} • ${row.transactions} transaksi',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MoneyText(
                              amount: row.netSpend,
                              style: AppTextStyles.bodyBold,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondaryTint : AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.secondary : AppColors.outline,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: selected ? AppColors.secondary : AppColors.text,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
