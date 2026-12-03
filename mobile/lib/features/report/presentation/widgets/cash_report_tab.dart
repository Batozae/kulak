import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/report_controller.dart';

/// Sub-tab Kas (/reports/cash).
class CashReportTab extends ConsumerWidget {
  const CashReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cashAsync = ref.watch(cashReportProvider);

    return cashAsync.when(
      loading: () => const StateView.loading(message: 'Memuat laporan kas...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat laporan kas.',
        onRetry: () => ref.invalidate(cashReportProvider),
      ),
      data: (data) {
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Shift', style: AppTextStyles.caption),
                      Text(
                        '${data.totalShifts} shift (${data.differenceShiftsCount} berselisih)',
                        style: AppTextStyles.bodyBold,
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Total Selisih', style: AppTextStyles.caption),
                      MoneyText(
                        amount: data.totalDifference,
                        style: AppTextStyles.sectionTitle.copyWith(
                          color: data.totalDifference == 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (data.items.isEmpty)
              const StateView.empty(
                icon: Icons.payments_outlined,
                message: 'Belum ada data shift pada rentang ini.',
              )
            else
              for (final s in data.items) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.cashierName ?? 'Kasir #${s.id}',
                            style: AppTextStyles.bodyBold,
                          ),
                          KBadge(
                            text: s.status == 'open'
                                ? 'Terbuka'
                                : s.status == 'force_closed'
                                ? 'Tutup Paksa'
                                : 'Ditutup',
                            variant: s.status == 'open'
                                ? KBadgeVariant.secondary
                                : KBadgeVariant.neutral,
                          ),
                        ],
                      ),
                      if (s.openedAt != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Buka: ${formatDateTime(s.openedAt!.toLocal())}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      _Row('Modal Awal', s.openingCash),
                      _Row('Penjualan Tunai', s.cashSales),
                      _Row('Kas Masuk / Keluar', s.cashIn - s.cashOut),
                      _Row('Refund Tunai', -s.refund),
                      const Divider(
                        height: AppSpacing.sm,
                        color: AppColors.outline,
                      ),
                      _Row('Kas Seharusnya', s.expectedCash),
                      if (s.countedCash != null)
                        _Row('Kas Fisik', s.countedCash!),
                      if (s.difference != null)
                        _Row(
                          'Selisih',
                          s.difference!,
                          color: s.difference == 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.amount, {this.color});

  final String label;
  final int amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.caption),
          MoneyText(
            amount: amount,
            style: AppTextStyles.captionBold.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
