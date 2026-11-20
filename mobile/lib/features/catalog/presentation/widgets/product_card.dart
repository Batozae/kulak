import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../data/models/product_model.dart';
import 'product_image.dart';

/// Kartu tampilan ringkas produk untuk daftar katalog (Dokumen 05 Bagian 5).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.categoryName,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final ProductModel product;
  final String? categoryName;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap ?? onEdit,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Foto Produk Kecil dengan fallback aman dan URL absolut
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.sm),
            child: Container(
              width: 56,
              height: 56,
              color: AppColors.background,
              child: ProductImage(
                imageUrl: product.imageUrl,
                width: 56,
                height: 56,
                iconSize: 28,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Informasi Utama Produk
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: AppTextStyles.bodyBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    MoneyText(
                      amount: product.sellPrice,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(' / ${product.unit}', style: AppTextStyles.caption),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Stok: ${product.stockQty}',
                      style: AppTextStyles.caption.copyWith(
                        color: product.isOutOfStock
                            ? AppColors.danger
                            : AppColors.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (product.isOutOfStock)
                      KBadge.danger('Habis')
                    else if (product.isLowStock)
                      KBadge.danger('Stok Menipis'),
                    if (categoryName != null)
                      KBadge(
                        text: categoryName!,
                        variant: KBadgeVariant.secondary,
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Menu Aksi (Edit & Hapus)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
            color: AppColors.surface,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.sm),
              side: const BorderSide(color: AppColors.outline, width: 1),
            ),
            onSelected: (value) {
              if (value == 'edit') {
                onEdit?.call();
              } else if (value == 'delete') {
                onDelete?.call();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Text('Edit Produk', style: AppTextStyles.body),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Text('Hapus Produk', style: AppTextStyles.body),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
