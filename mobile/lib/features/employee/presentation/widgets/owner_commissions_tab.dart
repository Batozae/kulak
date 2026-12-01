import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/employee_models.dart';
import '../controllers/attendance_controller.dart';
import '../pages/cashier_detail_page.dart';
import 'employee_report_filter_bar.dart';

/// Tab Upah & Komisi Pemilik di halaman Pegawai.
class OwnerCommissionsTab extends ConsumerWidget {
  const OwnerCommissionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commissionsAsync = ref.watch(ownerCommissionsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EmployeeReportFilterBar(),
        Expanded(
          child: commissionsAsync.when(
            loading: () => const StateView.loading(
              message: 'Memuat laporan upah & komisi...',
            ),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat laporan upah & komisi.',
              onRetry: () => ref.invalidate(ownerCommissionsProvider),
            ),
            data: (report) {
              if (report.items.isEmpty) {
                return const StateView.empty(
                  message: 'Tidak ada shift selesai atau data kasir pada rentang ini.',
                  icon: Icons.payments_outlined,
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(ownerCommissionsProvider);
                  await ref.read(ownerCommissionsProvider.future);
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
                                Text(
                                  'Total estimasi upah & komisi',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Estimasi dari shift, bukan slip gaji.',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          MoneyText(
                            amount: report.totalPayAll,
                            style: AppTextStyles.sectionTitle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final item in report.items) ...[
                      _CommissionCard(
                        item: item,
                        onOpenPaySetting: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CashierDetailPage(cashierId: item.userId),
                            ),
                          );
                        },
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

class _CommissionCard extends StatelessWidget {
  final CommissionUserReportModel item;
  final VoidCallback onOpenPaySetting;

  const _CommissionCard({required this.item, required this.onOpenPaySetting});

  @override
  Widget build(BuildContext context) {
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.userName, style: AppTextStyles.bodyBold),
              ),
              if (item.hasNoPaySetting)
                const KBadge(
                  text: 'Tarif belum diatur',
                  variant: KBadgeVariant.danger,
                ),
            ],
          ),
          if (item.hasNoPaySetting) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: KButton(
                text: 'Atur tarif kasir',
                variant: KButtonVariant.text,
                fullWidth: false,
                onPressed: onOpenPaySetting,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          _MetricRow(
            label: 'Jam kerja (${item.shifts} shift)',
            valueText: '${item.hours.toStringAsFixed(2)} jam',
          ),
          const SizedBox(height: AppSpacing.xs),
          _MetricRow(label: 'Omzet', amount: item.omzet),
          const SizedBox(height: AppSpacing.xs),
          _MetricRow(label: 'Upah', amount: item.wage),
          const SizedBox(height: AppSpacing.xs),
          _MetricRow(label: 'Komisi', amount: item.commission),
          const Divider(height: AppSpacing.md),
          _MetricRow(label: 'Total', amount: item.totalPay, emphasize: true),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final int? amount;
  final String? valueText;
  final bool emphasize;

  const _MetricRow({
    required this.label,
    this.amount,
    this.valueText,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = emphasize
        ? AppTextStyles.bodyBold
        : AppTextStyles.caption.copyWith(color: AppColors.textMuted);
    final valueStyle = emphasize ? AppTextStyles.bodyBold : AppTextStyles.body;

    return Row(
      children: [
        Expanded(child: Text(label, style: labelStyle)),
        if (amount != null)
          MoneyText(amount: amount!, style: valueStyle)
        else
          Text(valueText ?? '-', style: valueStyle),
      ],
    );
  }
}
