import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/sale.dart';
import '../controllers/checkout_controller.dart';

/// Dialog ringkasan setelah pembayaran berhasil.
class PaymentSuccessDialog extends ConsumerWidget {
  const PaymentSuccessDialog({super.key, required this.sale});

  final Sale sale;

  static Future<void> show(BuildContext context, {required Sale sale}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentSuccessDialog(sale: sale),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDownloading = ref.watch(
      checkoutControllerProvider.select((s) => s.isDownloadingReceipt),
    );

    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
                size: 56,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Pembayaran Berhasil',
                style: AppTextStyles.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                sale.invoiceNo ?? '#${sale.id}',
                style: AppTextStyles.bodyBold.copyWith(
                  color: AppColors.secondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: AppTextStyles.body),
                        MoneyText(
                          amount: sale.total,
                          style: AppTextStyles.sectionTitle,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Kembalian', style: AppTextStyles.body),
                        MoneyText(
                          amount: sale.changeAmount,
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: KButton(
                      text: 'Struk',
                      icon: Icons.receipt_long_outlined,
                      variant: KButtonVariant.secondary,
                      fullWidth: false,
                      isLoading: isDownloading,
                      onPressed: () async {
                        final err = await ref
                            .read(checkoutControllerProvider.notifier)
                            .openReceipt(sale.id, invoiceNo: sale.invoiceNo);
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: KButton(
                      text: 'Kembali',
                      variant: KButtonVariant.primary,
                      fullWidth: false,
                      onPressed: () {
                        ref
                            .read(checkoutControllerProvider.notifier)
                            .resetCompleted();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
