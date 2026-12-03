import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../catalog/presentation/widgets/product_image.dart';
import '../../domain/entities/cashier_product.dart';

/// Kartu produk untuk katalog kasir pada layar Jual.
class PosProductCard extends StatelessWidget {
  const PosProductCard({
    super.key,
    required this.product,
    required this.inCartQty,
    required this.onTap,
  });

  final CashierProduct product;
  final int inCartQty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = product.stockQty <= 0;

    return Opacity(
      opacity: isOutOfStock ? 0.55 : 1.0,
      child: KCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusButton,
                    ),
                    border: Border.all(color: AppColors.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ProductImage(
                    imageUrl: product.imageUrl,
                    width: 52,
                    height: 52,
                    iconSize: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: AppTextStyles.bodyBold,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: MoneyText(
                              amount: product.sellPrice,
                              textAlign: TextAlign.left,
                              style: AppTextStyles.bodyBold.copyWith(
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                          Text(
                            '/ ${product.unit}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: KBadge.stock(product.stockQty)),
                if (inCartQty > 0) ...[
                  const SizedBox(width: AppSpacing.xs),
                  KBadge(
                    text: '$inCartQty di keranjang',
                    variant: KBadgeVariant.secondary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
