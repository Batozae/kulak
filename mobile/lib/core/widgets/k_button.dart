import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum KButtonVariant { primary, secondary, danger, text }

/// Tombol standar Kulak sesuai spesifikasi 5.1 dan 5.5.
/// Varian: primary (Terracotta), secondary (Teal), danger (outline Danger + ikon), text.
/// Mendukung status loading dan tinggi target sentuh minimal 48 px.
class KButton extends StatelessWidget {
  const KButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = KButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.width,
    this.fullWidth = true,
  });

  final String text;
  final VoidCallback? onPressed;
  final KButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    Widget buildContent(Color contentColor, TextStyle textStyle) {
      if (isLoading) {
        return SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(contentColor),
          ),
        );
      }

      if (icon != null) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: contentColor),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                text,
                style: textStyle.copyWith(color: contentColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      }

      return Text(
        text,
        style: textStyle.copyWith(color: contentColor),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    Widget button;

    switch (variant) {
      case KButtonVariant.primary:
        button = ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.field,
            disabledBackgroundColor: AppColors.outline,
            disabledForegroundColor: AppColors.textMuted,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            ),
            textStyle: AppTextStyles.button,
          ),
          child: buildContent(AppColors.field, AppTextStyles.button),
        );
        break;

      case KButtonVariant.secondary:
        button = ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: AppColors.field,
            disabledBackgroundColor: AppColors.outline,
            disabledForegroundColor: AppColors.textMuted,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            ),
            textStyle: AppTextStyles.button.copyWith(color: AppColors.field),
          ),
          child: buildContent(
            AppColors.field,
            AppTextStyles.button.copyWith(color: AppColors.field),
          ),
        );
        break;

      case KButtonVariant.danger:
        // Aksi destruktif memakai tombol outline danger (Bagian 5.1)
        button = OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            backgroundColor: AppColors.transparent,
            disabledForegroundColor: AppColors.textMuted,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            side: BorderSide(
              color: effectiveOnPressed == null
                  ? AppColors.outline
                  : AppColors.danger,
              width: 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            ),
            textStyle: AppTextStyles.button.copyWith(color: AppColors.danger),
          ),
          child: buildContent(
            effectiveOnPressed == null ? AppColors.textMuted : AppColors.danger,
            AppTextStyles.button.copyWith(color: AppColors.danger),
          ),
        );
        break;

      case KButtonVariant.text:
        button = TextButton(
          onPressed: effectiveOnPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.secondary,
            disabledForegroundColor: AppColors.textMuted,
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            textStyle: AppTextStyles.buttonSecondary,
          ),
          child: buildContent(
            effectiveOnPressed == null
                ? AppColors.textMuted
                : AppColors.secondary,
            AppTextStyles.buttonSecondary,
          ),
        );
        break;
    }

    if (width != null) {
      return SizedBox(width: width, child: button);
    }

    if (fullWidth) {
      return LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.hasBoundedWidth) {
            return SizedBox(width: double.infinity, child: button);
          }
          return button;
        },
      );
    }

    return button;
  }
}
