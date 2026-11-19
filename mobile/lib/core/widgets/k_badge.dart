import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum KBadgeVariant {
  success,
  danger,
  secondary,
  neutral,
}

/// Lencana status Kulak (Dokumen 05_FRONTEND Bagian 5.1 & 5.5).
/// Digunakan untuk indikator stok, status transaksi, dan promo/diskon (tanpa warna amber).
class KBadge extends StatelessWidget {
  const KBadge({
    super.key,
    required this.text,
    this.variant = KBadgeVariant.neutral,
    this.icon,
  });

  /// Factory untuk stok barang: stok aman (success) atau stok habis (danger).
  factory KBadge.stock(int qty, {Key? key}) {
    if (qty > 0) {
      return KBadge(
        key: key,
        text: 'Stok: $qty',
        variant: KBadgeVariant.success,
        icon: Icons.check_circle_outline,
      );
    }
    return KBadge(
      key: key,
      text: 'Stok Habis',
      variant: KBadgeVariant.danger,
      icon: Icons.error_outline,
    );
  }

  /// Factory untuk diskon/promo (teks teal di atas tint teal 12%).
  factory KBadge.discount(String text, {Key? key}) {
    return KBadge(
      key: key,
      text: text,
      variant: KBadgeVariant.secondary,
      icon: Icons.local_offer_outlined,
    );
  }

  /// Factory untuk sukses
  factory KBadge.success(String text, {Key? key, IconData? icon}) {
    return KBadge(
      key: key,
      text: text,
      variant: KBadgeVariant.success,
      icon: icon,
    );
  }

  /// Factory untuk bahaya / galat
  factory KBadge.danger(String text, {Key? key, IconData? icon}) {
    return KBadge(
      key: key,
      text: text,
      variant: KBadgeVariant.danger,
      icon: icon,
    );
  }

  final String text;
  final KBadgeVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    switch (variant) {
      case KBadgeVariant.success:
        bg = AppColors.successTint;
        fg = AppColors.success;
        border = AppColors.success;
        break;
      case KBadgeVariant.danger:
        bg = AppColors.dangerTint;
        fg = AppColors.danger;
        border = AppColors.danger;
        break;
      case KBadgeVariant.secondary:
        bg = AppColors.secondaryTint;
        fg = AppColors.secondary;
        border = AppColors.secondary;
        break;
      case KBadgeVariant.neutral:
        bg = AppColors.surface;
        fg = AppColors.text;
        border = AppColors.outline;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            text,
            style: AppTextStyles.captionBold.copyWith(
              color: fg,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
