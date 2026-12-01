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
import '../controllers/report_controller.dart';
import '../controllers/report_export_controller.dart';
import 'report_export_sheet.dart';

/// Sub-tab Produk Terjual (/reports/products-sold).
class ProductsReportTab extends ConsumerWidget {
  const ProductsReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(productsSortProvider);
    final productsAsync = ref.watch(productsSoldProvider);

    return productsAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat produk terjual...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat laporan produk.',
        onRetry: () => ref.invalidate(productsSoldProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const StateView.empty(
            icon: Icons.inventory_2_outlined,
            message: 'Belum ada produk terjual pada rentang ini.',
          );
        }
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: KButton(
                    text: 'Ekspor Laporan',
                    icon: Icons.download_outlined,
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () {
                      ref
                          .read(reportExportControllerProvider.notifier)
                          .clearError();
                      ReportExportSheet.show(
                        context,
                        target: ReportExportTarget.productsSold,
                      );
                    },
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final p = items[index];
                  return KCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KBadge(
                              text: '#${index + 1}',
                              variant: KBadgeVariant.secondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: AppTextStyles.bodyBold),
                                  if (p.barcode != null)
                                    Text(
                                      p.barcode!,
                                      style: AppTextStyles.caption,
                                    ),
                                ],
                              ),
                            ),
                            if (sort == 'qty')
                              Text(
                                '${p.qty} pcs',
                                style: AppTextStyles.sectionTitle.copyWith(
                                  color: AppColors.secondary,
                                ),
                              )
                            else if (sort == 'revenue')
                              MoneyText(
                                amount: p.revenue,
                                style: AppTextStyles.sectionTitle.copyWith(
                                  color: AppColors.secondary,
                                ),
                              )
                            else
                              MoneyText(
                                amount: p.grossProfit,
                                style: AppTextStyles.sectionTitle.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const Divider(height: 1, color: AppColors.outline),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCol(
                                label: 'Qty Terjual',
                                isActive: sort == 'qty',
                                child: Text(
                                  '${p.qty}',
                                  style: sort == 'qty'
                                      ? AppTextStyles.bodyBold.copyWith(
                                          color: AppColors.secondary,
                                        )
                                      : AppTextStyles.bodyBold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _MetricCol(
                                label: 'Pendapatan',
                                isActive: sort == 'revenue',
                                child: MoneyText(
                                  amount: p.revenue,
                                  textAlign: TextAlign.left,
                                  style: sort == 'revenue'
                                      ? AppTextStyles.bodyBold.copyWith(
                                          color: AppColors.secondary,
                                        )
                                      : AppTextStyles.bodyBold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _MetricCol(
                                label: 'Laba Kotor',
                                isActive: sort == 'profit',
                                child: MoneyText(
                                  amount: p.grossProfit,
                                  textAlign: TextAlign.left,
                                  style: sort == 'profit'
                                      ? AppTextStyles.bodyBold.copyWith(
                                          color: AppColors.success,
                                        )
                                      : AppTextStyles.bodyBold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({
    required this.label,
    required this.isActive,
    required this.child,
  });

  final String label;
  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: isActive
              ? AppTextStyles.captionBold.copyWith(color: AppColors.secondary)
              : AppTextStyles.caption,
        ),
        const SizedBox(height: 2),
        child,
      ],
    );
  }
}
