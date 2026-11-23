import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/shift_entity.dart';

/// Dialog hasil rekonsiliasi kas penutupan shift (Dokumen 02 Bagian 5 & 6).
/// Menampilkan hasil perbandingan uang fisik vs saldo yang diharapkan oleh sistem.
class ReconciliationDialog extends StatelessWidget {
  const ReconciliationDialog({super.key, required this.shift});

  final ShiftEntity shift;

  static Future<void> show({
    required BuildContext context,
    required ShiftEntity shift,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReconciliationDialog(shift: shift),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expected = shift.expectedCash ?? 0;
    final counted = shift.countedCash ?? 0;
    final diff = shift.difference ?? (counted - expected);

    final isBalanced = diff == 0;
    final isSurplus = diff > 0;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        side: const BorderSide(color: AppColors.outline, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Ikon Status
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isBalanced
                        ? AppColors.secondaryTint
                        : (isSurplus
                              ? AppColors.secondaryTint
                              : AppColors.dangerTint),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isBalanced
                        ? Icons.check_circle_outline
                        : (isSurplus
                              ? Icons.trending_up
                              : Icons.warning_amber_rounded),
                    color: isBalanced
                        ? AppColors.secondary
                        : (isSurplus ? AppColors.secondary : AppColors.danger),
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Shift Berhasil Ditutup',
                style: AppTextStyles.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Hasil rekonsiliasi kas shift #${shift.id}',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Rincian Nilai Rekonsiliasi
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    _buildRow('Modal Awal', formatRupiah(shift.openingCash)),
                    const Divider(height: AppSpacing.lg),
                    _buildRow('Saldo Diharapkan', formatRupiah(expected)),
                    const SizedBox(height: AppSpacing.xs),
                    _buildRow('Uang Fisik Dihitung', formatRupiah(counted)),
                    const Divider(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Selisih Kas',
                          style: AppTextStyles.bodyBold,
                        ),
                        Row(
                          children: [
                            MoneyText(
                              amount: diff,
                              style: AppTextStyles.sectionTitle.copyWith(
                                color: isBalanced
                                    ? AppColors.success
                                    : (isSurplus
                                          ? AppColors.secondary
                                          : AppColors.danger),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            if (isBalanced)
                              KBadge.success('Pas')
                            else if (isSurplus)
                              KBadge(
                                text: 'Lebih',
                                variant: KBadgeVariant.secondary,
                              )
                            else
                              KBadge.danger('Kurang'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (shift.closeNote != null && shift.closeNote!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catatan Penutupan:',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 2),
                      Text(shift.closeNote!, style: AppTextStyles.body),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.xl),
              KButton(
                text: 'Selesai',
                variant: KButtonVariant.primary,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        Text(value, style: AppTextStyles.bodyBold),
      ],
    );
  }
}
