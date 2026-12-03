import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';

/// Dialog untuk menampilkan PIN sementara satu kali dengan tombol salin.
class TempPinDialog extends StatelessWidget {
  const TempPinDialog({
    super.key,
    required this.tempPin,
    this.title = 'PIN Sementara Kasir',
  });

  final String tempPin;
  final String title;

  static Future<void> show(
    BuildContext context, {
    required String tempPin,
    String title = 'PIN Sementara Kasir',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TempPinDialog(tempPin: tempPin, title: title),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppTextStyles.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Text(
                  tempPin,
                  style: AppTextStyles.totalAmount.copyWith(
                    letterSpacing: 6,
                    color: AppColors.secondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Catat atau salin PIN ini sekarang. PIN sementara hanya ditampilkan sekali dan tidak akan ditampilkan lagi.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              KButton(
                text: 'Salin PIN',
                icon: Icons.copy_outlined,
                variant: KButtonVariant.secondary,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: tempPin));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('PIN disalin ke clipboard.'),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              KButton(
                text: 'Tutup',
                variant: KButtonVariant.primary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
