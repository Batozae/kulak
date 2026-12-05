import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../controllers/current_shift_controller.dart';
import 'reconciliation_dialog.dart';

/// Form Bottom Sheet untuk Penutupan Shift Kasir (Blind Close) (Dokumen 05 Bagian 5 & Dokumen 02 Bagian 5).
/// Tidak menampilkan saldo yang diharapkan sebelum kasir memasukkan dan mengirim uang fisik yang dihitung.
class CloseShiftSheet extends ConsumerStatefulWidget {
  const CloseShiftSheet({super.key});

  static Future<void> show(BuildContext context) {
    return KBottomSheet.show(
      context: context,
      title: 'Tutup Shift (Blind Close)',
      child: const CloseShiftSheet(),
    );
  }

  @override
  ConsumerState<CloseShiftSheet> createState() => _CloseShiftSheetState();
}

class _CloseShiftSheetState extends ConsumerState<CloseShiftSheet> {
  final _countedCashController = TextEditingController();
  final _closeNoteController = TextEditingController();

  String? _countedCashError;
  String? _closeNoteError;
  String? _generalError;
  bool _isLoading = false;

  @override
  void dispose() {
    _countedCashController.dispose();
    _closeNoteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    setState(() {
      _countedCashError = null;
      _closeNoteError = null;
      _generalError = null;
    });

    final countedText = _countedCashController.text.trim();
    final closeNote = _closeNoteController.text.trim();

    final countedCash = parseRupiahInput(countedText);
    if (countedText.isEmpty || countedCash == null || countedCash < 0) {
      setState(
        () => _countedCashError =
            'Uang fisik wajib diisi angka valid (minimal 0).',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final closedShift = await ref
          .read(currentShiftControllerProvider.notifier)
          .closeShift(
            countedCash: countedCash,
            closeNote: closeNote.isNotEmpty ? closeNote : null,
          );

      if (mounted) {
        Navigator.of(context).pop();
        // Tampilkan dialog rekonsiliasi hasil penutupan shift
        ReconciliationDialog.show(context: context, shift: closedShift);
      }
    } on ValidationException catch (e) {
      setState(() {
        _countedCashError = e.firstErrorFor('counted_cash');
        _closeNoteError = e.firstErrorFor('close_note');
        if (_countedCashError == null && _closeNoteError == null) {
          _generalError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(() => _generalError = e.message);
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(
        () => _generalError = 'Terjadi kesalahan sistem. Silakan coba kembali.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_generalError != null) ...[
          KCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.danger,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _generalError!,
                    style: AppTextStyles.body.copyWith(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Penjelasan Blind Close
        KCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                color: AppColors.secondary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Hitung seluruh uang fisik di laci kasir dan masukkan nominalnya di bawah ini. Hasil rekonsiliasi selisih akan ditampilkan setelah penutupan shift.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.text),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Input Uang Fisik Kasir
        KTextField(
          controller: _countedCashController,
          label: 'Total Uang Fisik di Laci Kas *',
          hint: '0',
          isRupiah: true,
          errorText: _countedCashError,
          autofocus: true,
        ),
        const SizedBox(height: AppSpacing.md),

        // Catatan Penutupan (opsional bila pas, wajib bila ada selisih)
        KTextField(
          controller: _closeNoteController,
          label: 'Catatan Penutupan',
          hint: 'Catatan kondisi kas atau alasan jika ada selisih uang',
          errorText: _closeNoteError,
          maxLines: 2,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Tombol Submit Penutupan
        KButton(
          text: 'Tutup Shift Sekarang',
          variant: KButtonVariant.primary,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
