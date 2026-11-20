import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'k_button.dart';

enum _StateMode { loading, error, empty }

/// Tampilan state terpadu Kulak (Dokumen 05_FRONTEND Bagian 3 & 5.5).
/// Menangani tiga status utama: loading, error (dengan tombol coba lagi), dan kosong.
class StateView extends StatelessWidget {
  const StateView.loading({super.key, this.message = 'Memuat data...'})
    : _mode = _StateMode.loading,
      onRetry = null,
      retryLabel = 'Coba Lagi',
      icon = null,
      action = null;

  const StateView.error({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Coba Lagi',
  }) : _mode = _StateMode.error,
       icon = Icons.error_outline,
       action = null;

  const StateView.empty({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  }) : _mode = _StateMode.empty,
       onRetry = null,
       retryLabel = 'Coba Lagi';

  final _StateMode _mode;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    switch (_mode) {
      case _StateMode.loading:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.secondary,
                    ),
                  ),
                ),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    message,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        );

      case _StateMode.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon ?? Icons.error_outline,
                  size: 48,
                  color: AppColors.danger,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(color: AppColors.text),
                  textAlign: TextAlign.center,
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  KButton(
                    text: retryLabel,
                    icon: Icons.refresh_outlined,
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        );

      case _StateMode.empty:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon ?? Icons.inbox_outlined,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  action!,
                ],
              ],
            ),
          ),
        );
    }
  }
}
