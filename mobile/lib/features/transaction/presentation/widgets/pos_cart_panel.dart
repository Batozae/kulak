import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../domain/entities/cart_item.dart';
import '../controllers/cart_controller.dart';
import '../controllers/checkout_controller.dart';
import 'customer_picker_sheet.dart';

/// Panel keranjang belanja kasir (digunakan di panel kanan desktop atau di KBottomSheet seluler).
class PosCartPanel extends ConsumerWidget {
  const PosCartPanel({
    super.key,
    required this.onPayPressed,
    required this.onHoldPressed,
    this.onWarning,
    this.isInSheet = false,
  });

  final VoidCallback onPayPressed;
  final VoidCallback onHoldPressed;
  final ValueChanged<String>? onWarning;
  final bool isInSheet;

  Future<void> _pickCustomer(BuildContext context, WidgetRef ref) async {
    final current = ref.read(cartControllerProvider).selectedCustomer;
    final res = await CustomerPickerSheet.show(
      context,
      selectedCustomer: current,
    );
    if (res != null && res.changed) {
      ref.read(cartControllerProvider.notifier).selectCustomer(res.customer);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    final checkout = ref.watch(checkoutControllerProvider);

    return Container(
      decoration: isInSheet
          ? null
          : BoxDecoration(
              color: AppColors.surface,
              border: const Border(
                left: BorderSide(color: AppColors.outline, width: 1),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Keranjang & Pelanggan Opsional
          Padding(
            padding: EdgeInsets.all(isInSheet ? 0 : AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isInSheet) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Keranjang', style: AppTextStyles.sectionTitle),
                      if (!cart.isEmpty)
                        Text(
                          '${cart.totalQty} item',
                          style: AppTextStyles.captionBold.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                KCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  onTap: () => _pickCustomer(context, ref),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: cart.selectedCustomer != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cart.selectedCustomer!.name,
                                    style: AppTextStyles.bodyBold,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    cart.selectedCustomer!.phone,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              )
                            : Text(
                                'Pilih Pelanggan (Opsional)',
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                      ),
                      if (cart.selectedCustomer != null)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Hapus pelanggan',
                          onPressed: () => ref
                              .read(cartControllerProvider.notifier)
                              .selectCustomer(null),
                        )
                      else
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (!isInSheet)
            const Divider(height: 1, thickness: 1, color: AppColors.outline),

          // Daftar Item Keranjang
          Expanded(
            child: cart.isEmpty
                ? const StateView.empty(
                    message:
                        'Keranjang masih kosong. Pilih produk untuk mulai transaksi.',
                    icon: Icons.shopping_cart_outlined,
                  )
                : ListView.separated(
                    padding: EdgeInsets.symmetric(
                      horizontal: isInSheet ? 0 : AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return _CartItemTile(
                        item: item,
                        onIncrement: () {
                          final warning = ref
                              .read(cartControllerProvider.notifier)
                              .incrementQty(item.product.id);
                          if (warning != null) onWarning?.call(warning);
                        },
                        onDecrement: () => ref
                            .read(cartControllerProvider.notifier)
                            .decrementQty(item.product.id),
                        onRemove: () => ref
                            .read(cartControllerProvider.notifier)
                            .removeItem(item.product.id),
                      );
                    },
                  ),
          ),

          // Footer Subtotal + Aksi Tunda & Bayar
          Container(
            padding: EdgeInsets.fromLTRB(
              isInSheet ? 0 : AppSpacing.lg,
              AppSpacing.md,
              isInSheet ? 0 : AppSpacing.lg,
              isInSheet ? 0 : AppSpacing.lg,
            ),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.outline, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal', style: AppTextStyles.sectionTitle),
                    MoneyText(
                      amount: cart.subtotal,
                      style: AppTextStyles.totalAmount,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Promo dan total akhir dihitung otomatis oleh server saat pembayaran.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: KButton(
                        text: 'Tunda',
                        icon: Icons.pause_circle_outline,
                        variant: KButtonVariant.secondary,
                        fullWidth: false,
                        isLoading: checkout.isSubmitting,
                        onPressed: cart.isEmpty || checkout.isSubmitting
                            ? null
                            : onHoldPressed,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: KButton(
                        text: 'Bayar',
                        icon: Icons.payments_outlined,
                        variant: KButtonVariant.primary,
                        fullWidth: false,
                        isLoading: checkout.isSubmitting,
                        onPressed: cart.isEmpty || checkout.isSubmitting
                            ? null
                            : onPayPressed,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isAtMax = item.qty >= item.product.stockQty;

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      style: AppTextStyles.bodyBold,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    MoneyText(
                      amount: item.product.sellPrice,
                      textAlign: TextAlign.left,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                  size: 20,
                ),
                tooltip: 'Hapus item',
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _QtyButton(
                    icon: Icons.remove,
                    onPressed: onDecrement,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      '${item.qty}',
                      style: AppTextStyles.bodyBold,
                    ),
                  ),
                  _QtyButton(
                    icon: Icons.add,
                    onPressed: isAtMax ? null : onIncrement,
                  ),
                ],
              ),
              MoneyText(
                amount: item.lineSubtotal,
                style: AppTextStyles.bodyBold,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
          border: Border.all(color: AppColors.outline),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onPressed == null ? AppColors.textMuted : AppColors.text,
        ),
      ),
    );
  }
}
