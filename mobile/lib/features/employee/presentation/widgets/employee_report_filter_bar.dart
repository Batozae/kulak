import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/k_filter_chip.dart';
import '../../../report/presentation/controllers/report_controller.dart';
import '../controllers/attendance_controller.dart';
import '../controllers/employee_controller.dart';

/// Bar filter bersama (rentang tanggal + dropdown kasir) untuk tab Absensi dan Upah & Komisi.
class EmployeeReportFilterBar extends ConsumerWidget {
  const EmployeeReportFilterBar({super.key});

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
        .read(employeeDateRangeProvider.notifier)
        .selectCustomRange(picked.start, picked.end);
    if (err != null && context.mounted) {
      showAppSnack(context, err);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(employeeDateRangeProvider);
    final rangeNotifier = ref.read(employeeDateRangeProvider.notifier);
    final selectedUserId = ref.watch(employeeAttendanceFilterUserProvider);
    final cashiers =
        ref.watch(employeeListControllerProvider).value?.cashiers ?? const [];

    return Container(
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
                KFilterChip(
                  label: '7 Hari',
                  selected: range.preset == ReportDatePreset.sevenDays,
                  onSelected: (_) => rangeNotifier.selectSevenDays(),
                ),
                const SizedBox(width: AppSpacing.xs),
                KFilterChip(
                  label: '30 Hari',
                  selected: range.preset == ReportDatePreset.thirtyDays,
                  onSelected: (_) => rangeNotifier.selectThirtyDays(),
                ),
                const SizedBox(width: AppSpacing.xs),
                KFilterChip(
                  label: 'Bulan Ini',
                  selected: range.preset == ReportDatePreset.thisMonth,
                  onSelected: (_) => rangeNotifier.selectThisMonth(),
                ),
                const SizedBox(width: AppSpacing.xs),
                KFilterChip(
                  label: range.preset == ReportDatePreset.custom
                      ? '${formatDate(range.from)} - ${formatDate(range.to)}'
                      : 'Kustom',
                  selected: range.preset == ReportDatePreset.custom,
                  onSelected: (_) => _pickCustomRange(context, ref, range),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<int?>(
            initialValue: cashiers.any((c) => c.id == selectedUserId)
                ? selectedUserId
                : null,
            decoration: const InputDecoration(
              labelText: 'Kasir',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Semua kasir'),
              ),
              for (final c in cashiers)
                DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
            ],
            onChanged: (val) => ref
                .read(employeeAttendanceFilterUserProvider.notifier)
                .select(val),
          ),
        ],
      ),
    );
  }
}
