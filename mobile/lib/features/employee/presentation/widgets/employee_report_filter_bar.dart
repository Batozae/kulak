import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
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
