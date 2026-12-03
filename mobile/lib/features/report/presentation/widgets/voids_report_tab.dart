import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/report_controller.dart';

/// Sub-tab Void & Refund (/reports/voids).
class VoidsReportTab extends ConsumerWidget {
  const VoidsReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voidsAsync = ref.watch(voidsReportControllerProvider);
    final controller = ref.read(voidsReportControllerProvider.notifier);

    return voidsAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat laporan void & refund...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat laporan void & refund.',
        onRetry: () => controller.refresh(),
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
                      const Text(
                        'Total Retur/Void',
                        style: AppTextStyles.caption,
                      ),
                      Text(
                        '${data.totalCount} kasus (${data.rejectedCount} ditolak)',
                        style: AppTextStyles.bodyBold,
                      ),
                    ],
                  ),
                  MoneyText(
                    amount: data.totalAmount,
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (data.items.isEmpty)
              const StateView.empty(
                icon: Icons.assignment_return_outlined,
                message: 'Tidak ada void atau refund pada rentang ini.',
              )
            else ...[
              for (final item in data.items) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.invoiceNo ?? '#${item.id}',
                            style: AppTextStyles.bodyBold,
                          ),
                          KBadge.danger(
                            item.type == 'void' ? 'Void' : 'Refund',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Kasir: ${item.cashierName ?? '-'} | ${item.refundMethod ?? '-'}',
                            style: AppTextStyles.caption,
                          ),
                          MoneyText(
                            amount: item.refundAmount,
                            style: AppTextStyles.bodyBold.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                      if (item.reason != null && item.reason!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Alasan: ${item.reason}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                      if (item.createdAt != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          formatDateTime(item.createdAt!.toLocal()),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (data.hasMore)
                Center(
                  child: KButton(
                    text: 'Muat Lagi',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    isLoading: controller.isLoadingMore,
                    onPressed: () => controller.loadMore(),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
