import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_text_field.dart';

/// Dialog konfirmasi tutup paksa shift terbuka oleh pemilik usaha (Dokumen 02 Bagian 4 & 5).
/// Membutuhkan catatan penutupan wajib sesuai aturan bisnis kulak.
class ForceCloseDialog extends StatefulWidget {
  const ForceCloseDialog({super.key, required this.shiftId});

  final int shiftId;

  static Future<({String closeNote, int? countedCash})?> show({
    required BuildContext context,
    required int shiftId,
  }) {
    return showDialog<({String closeNote, int? countedCash})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ForceCloseDialog(shiftId: shiftId),
    );
  }

  @override
  State<ForceCloseDialog> createState() => _ForceCloseDialogState();
}

class _ForceCloseDialogState extends State<ForceCloseDialog> {
  final _noteController = TextEditingController();
  final _countedCashController = TextEditingController();
  String? _noteError;

  @override
  void dispose() {
    _noteController.dispose();
    _countedCashController.dispose();
    super.dispose();
  }

  void _confirm() {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(
        () => _noteError = 'Alasan / catatan tutup paksa shift wajib diisi.',
      );
      return;
    }

    final countedText = _countedCashController.text.trim();
    final countedCash = countedText.isEmpty
        ? null
        : parseRupiahInput(countedText);

    Navigator.of(context).pop((closeNote: note, countedCash: countedCash));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        side: const BorderSide(color: AppColors.outline, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.danger,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Tutup Paksa Shift #${widget.shiftId}',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tindakan ini akan mengakhiri sesi kasir secara sepihak dan tercatat di audit log. Masukkan alasan penutupan paksa.',
                style: AppTextStyles.caption.copyWith(color: AppColors.text),
              ),
              const SizedBox(height: AppSpacing.lg),

              KTextField(
                controller: _noteController,
                label: 'Alasan / Catatan Penutupan Paksa *',
                hint: 'contoh: Kasir berhalangan hadir, pergantian darurat',
                errorText: _noteError,
                maxLines: 2,
                autofocus: true,
              ),
              const SizedBox(height: AppSpacing.md),

              KTextField(
                controller: _countedCashController,
                label: 'Uang Fisik Dihitung (Opsional)',
                hint: '0',
                isRupiah: true,
              ),
              const SizedBox(height: AppSpacing.xl),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  KButton(
                    text: 'Tutup Paksa Sekarang',
                    variant: KButtonVariant.danger,
                    fullWidth: false,
                    onPressed: _confirm,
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
