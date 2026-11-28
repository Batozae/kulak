import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/report_controller.dart';

/// Sub-tab Diskon (/reports/discounts).
class DiscountsReportTab extends ConsumerWidget {
  const DiscountsReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discountsAsync = ref.watch(discountsReportProvider);

    return discountsAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat laporan diskon...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat laporan diskon.',
        onRetry: () => ref.invalidate(discountsReportProvider),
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
                      const Text('Total Diskon', style: AppTextStyles.caption),
                      MoneyText(
                        amount: data.totalDiscount,
                        style: AppTextStyles.sectionTitle.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Transaksi Berdiskon',
                        style: AppTextStyles.caption,
                      ),
                      Text(
                        '${data.discountedTransactions}',
                        style: AppTextStyles.sectionTitle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Rincian per Promo', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.sm),
            if (data.promos.isEmpty)
              const StateView.empty(
                icon: Icons.local_offer_outlined,
                message: 'Belum ada penggunaan promo pada rentang ini.',
              )
            else
              for (final p in data.promos) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: AppTextStyles.bodyBold),
                            Text(
                              '${p.transactions} transaksi',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      MoneyText(
                        amount: p.discountAmount,
                        style: AppTextStyles.bodyBold,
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
