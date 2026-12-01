import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../controllers/report_controller.dart';
import '../widgets/audit_log_tab.dart';
import '../widgets/cash_report_tab.dart';
import '../widgets/discounts_report_tab.dart';
import '../widgets/products_report_tab.dart';
import '../widgets/sales_report_tab.dart';
import '../widgets/voids_report_tab.dart';

/// Halaman Laporan Pemilik dengan filter rentang tanggal bersama dan 6 sub-tab.
class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomRange(ReportDateRangeState current) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: current.from, end: current.to),
    );
    if (picked == null || !mounted) return;

    final err = ref
        .read(reportDateRangeProvider.notifier)
        .selectCustomRange(picked.start, picked.end);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(reportDateRangeProvider);
    final rangeNotifier = ref.read(reportDateRangeProvider.notifier);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: const [NotificationBellButton()],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.secondary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Penjualan'),
            Tab(text: 'Produk'),
            Tab(text: 'Diskon'),
            Tab(text: 'Void/Refund'),
            Tab(text: 'Kas'),
            Tab(text: 'Audit log'),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter rentang tanggal bersama
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _RangeChip(
                    label: '7 Hari',
                    selected: range.preset == ReportDatePreset.sevenDays,
                    onTap: rangeNotifier.selectSevenDays,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _RangeChip(
                    label: '30 Hari',
                    selected: range.preset == ReportDatePreset.thirtyDays,
                    onTap: rangeNotifier.selectThirtyDays,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _RangeChip(
                    label: 'Bulan Ini',
                    selected: range.preset == ReportDatePreset.thisMonth,
                    onTap: rangeNotifier.selectThisMonth,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _RangeChip(
                    label: range.preset == ReportDatePreset.custom
                        ? '${formatDate(range.from)} - ${formatDate(range.to)}'
                        : 'Kustom',
                    selected: range.preset == ReportDatePreset.custom,
                    onTap: () => _pickCustomRange(range),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                SalesReportTab(),
                ProductsReportTab(),
                DiscountsReportTab(),
                VoidsReportTab(),
                CashReportTab(),
                AuditLogTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.secondary.withValues(alpha: 0.14),
      backgroundColor: AppColors.background,
      side: BorderSide(
        color: selected ? AppColors.secondary : AppColors.outline,
      ),
      labelStyle: AppTextStyles.captionBold.copyWith(
        color: selected ? AppColors.secondary : AppColors.text,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
