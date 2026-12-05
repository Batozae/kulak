import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/sale.dart';
import '../controllers/checkout_controller.dart';

/// Hasil penutupan PaymentSheet: apakah pembayaran berhasil atau dibatalkan/konflik stok.
class PaymentSheetResult {
  final Sale? completedSale;
  final String? stockConflictMessage;

  const PaymentSheetResult({this.completedSale, this.stockConflictMessage});
}

/// Bottom sheet pembayaran kasir (menampilkan subtotal, diskon, total dari server).
class PaymentSheet extends ConsumerStatefulWidget {
  const PaymentSheet({
    super.key,
    required this.pendingSale,
    this.isPendingContinuation = false,
  });

  final Sale pendingSale;
  final bool isPendingContinuation;

  static Future<PaymentSheetResult?> show(
    BuildContext context, {
    required Sale pendingSale,
    bool isPendingContinuation = false,
  }) {
    return KBottomSheet.show<PaymentSheetResult>(
      context: context,
      title: 'Pembayaran',
      blur: false,
      isDismissible: false,
      enableDrag: false,
      child: PaymentSheet(
        pendingSale: pendingSale,
        isPendingContinuation: isPendingContinuation,
      ),
    );
  }

  @override
  ConsumerState<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<PaymentSheet> {
  String _method = 'cash';
  final _cashController = TextEditingController();
  final _referenceController = TextEditingController();
  String? _amountError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _cashController.text = formatRupiahInput(widget.pendingSale.total);
  }

  @override
  void dispose() {
    _cashController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  int get _enteredCash => parseRupiahInput(_cashController.text) ?? 0;

  List<int> _quickAmounts(int total) {
    final candidates = <int>{
      total,
      10000,
      20000,
      50000,
      100000,
      ((total + 9999) ~/ 10000) * 10000,
      ((total + 49999) ~/ 50000) * 50000,
    }.where((v) => v >= total).toList()..sort();
    return candidates.take(4).toList();
  }

  Future<void> _confirmPay() async {
    final total = widget.pendingSale.total;
    final amount = _method == 'qris' ? total : _enteredCash;

    if (_method == 'cash' && amount < total) {
      setState(() {
        _amountError = 'Nominal tunai minimal ${formatRupiah(total)}.';
      });
      return;
    }

    setState(() {
      _amountError = null;
      _generalError = null;
    });

    final res = await ref
        .read(checkoutControllerProvider.notifier)
        .confirmPayment(
          saleId: widget.pendingSale.id,
          method: _method,
          amount: amount,
          reference: _method == 'qris' ? _referenceController.text : null,
          clearCartOnSuccess: !widget.isPendingContinuation,
          existingPendingSale: widget.isPendingContinuation
              ? widget.pendingSale
              : null,
        );

    if (!mounted) return;

    if (res.sale != null) {
      Navigator.of(context).pop(PaymentSheetResult(completedSale: res.sale));
      return;
    }

    if (res.isStockConflict) {
      Navigator.of(context)
          .pop(PaymentSheetResult(stockConflictMessage: res.errorMessage));
      return;
    }

    setState(() {
      _generalError = res.errorMessage ?? 'Pembayaran gagal.';
    });
  }

  void _cancelSheet() {
    Navigator.of(context).pop(const PaymentSheetResult());
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.pendingSale;
    final isSubmitting = ref.watch(
      checkoutControllerProvider.select((s) => s.isSubmitting),
    );
    final change = _method == 'cash' ? (_enteredCash - sale.total) : 0;
    final quickChips = _quickAmounts(sale.total);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ringkasan Tagihan dari Server
          KCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal', style: AppTextStyles.body),
                    MoneyText(amount: sale.subtotal),
                  ],
                ),
                if (sale.discountTotal > 0) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      KBadge.discount('Diskon Promo'),
                      MoneyText(
                        amount: -sale.discountTotal,
                        style: AppTextStyles.bodyBold.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Divider(height: 1, color: AppColors.outline),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Bayar',
                      style: AppTextStyles.sectionTitle,
                    ),
                    MoneyText(
                      amount: sale.total,
                      style: AppTextStyles.totalAmount,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Pilihan Metode Pembayaran
          Row(
            children: [
              Expanded(
                child: KButton(
                  text: 'Tunai',
                  icon: Icons.payments_outlined,
                  variant: _method == 'cash'
                      ? KButtonVariant.secondary
                      : KButtonVariant.text,
                  fullWidth: false,
                  onPressed: isSubmitting
                      ? null
                      : () => setState(() {
                          _method = 'cash';
                          _amountError = null;
                        }),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: KButton(
                  text: 'QRIS',
                  icon: Icons.qr_code_2_outlined,
                  variant: _method == 'qris'
                      ? KButtonVariant.secondary
                      : KButtonVariant.text,
                  fullWidth: false,
                  onPressed: isSubmitting
                      ? null
                      : () => setState(() {
                          _method = 'qris';
                          _amountError = null;
                        }),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          if (_method == 'cash') ...[
            KTextField(
              controller: _cashController,
              label: 'Nominal Diterima',
              isRupiah: true,
              errorText: _amountError,
              onChanged: (_) => setState(() => _amountError = null),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: quickChips.map((chipAmount) {
                final label = chipAmount == sale.total
                    ? 'Uang Pas'
                    : formatRupiah(chipAmount);
                return ActionChip(
                  label: Text(label, style: AppTextStyles.captionBold),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.outline),
                  onPressed: isSubmitting
                      ? null
                      : () {
                          setState(() {
                            _cashController.text = formatRupiahInput(
                              chipAmount,
                            );
                            _amountError = null;
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Kembalian', style: AppTextStyles.bodyBold),
                MoneyText(
                  amount: change < 0 ? 0 : change,
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: change < 0 ? AppColors.danger : AppColors.success,
                  ),
                ),
              ],
            ),
          ] else ...[
            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Nominal QRIS (Pas)', style: AppTextStyles.body),
                  MoneyText(
                    amount: sale.total,
                    style: AppTextStyles.sectionTitle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            KTextField(
              controller: _referenceController,
              label: 'Referensi QRIS (Opsional)',
              hint: 'Nomor referensi / approval code',
            ),
          ],

          if (_generalError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _generalError!,
              style: AppTextStyles.body.copyWith(color: AppColors.danger),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          Row(
            children: [
              Expanded(
                child: KButton(
                  text: 'Batal',
                  variant: KButtonVariant.secondary,
                  fullWidth: false,
                  onPressed: isSubmitting ? null : _cancelSheet,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: KButton(
                  text: 'Konfirmasi Bayar',
                  variant: KButtonVariant.primary,
                  fullWidth: false,
                  isLoading: isSubmitting,
                  onPressed: _confirmPay,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
