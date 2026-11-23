import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../controllers/current_shift_controller.dart';

/// Form Bottom Sheet untuk mencatat Kas Masuk / Kas Keluar (Dokumen 02 Bagian 4).
class CashMovementSheet extends ConsumerStatefulWidget {
  const CashMovementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return KBottomSheet.show(
      context: context,
      title: 'Catat Kas Masuk / Keluar',
      child: const CashMovementSheet(),
    );
  }

  @override
  ConsumerState<CashMovementSheet> createState() => _CashMovementSheetState();
}

class _CashMovementSheetState extends ConsumerState<CashMovementSheet> {
  String _selectedType = 'in'; // 'in' atau 'out'
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();

  String? _amountError;
  String? _reasonError;
  String? _generalError;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    setState(() {
      _amountError = null;
      _reasonError = null;
      _generalError = null;
    });

    final amountText = _amountController.text.trim();
    final reason = _reasonController.text.trim();

    final amount = int.tryParse(amountText);
    bool hasError = false;

    if (amountText.isEmpty || amount == null || amount <= 0) {
      _amountError = 'Nominal kas wajib diisi angka lebih dari 0.';
      hasError = true;
    }

    if (reason.isEmpty) {
      _reasonError = 'Alasan mutasi kas wajib diisi.';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref
          .read(currentShiftControllerProvider.notifier)
          .recordCashMovement(
            type: _selectedType,
            amount: amount!,
            reason: reason,
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _selectedType == 'in'
                  ? 'Kas masuk berhasil dicatat.'
                  : 'Kas keluar berhasil dicatat.',
            ),
          ),
        );
      }
    } on ValidationException catch (e) {
      setState(() {
        _amountError = e.firstErrorFor('amount');
        _reasonError = e.firstErrorFor('reason');
        if (_amountError == null && _reasonError == null) {
          _generalError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(() => _generalError = e.message);
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (e, st) {
      debugPrint('Error recordCashMovement: $e\n$st');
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

        // Pilihan Jenis Mutasi (Kas Masuk / Kas Keluar)
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Kas Masuk (+)')),
                selected: _selectedType == 'in',
                selectedColor: AppColors.secondary,
                labelStyle: TextStyle(
                  color: _selectedType == 'in'
                      ? AppColors.field
                      : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (val) {
                  if (val) setState(() => _selectedType = 'in');
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Kas Keluar (-)')),
                selected: _selectedType == 'out',
                selectedColor: AppColors.danger,
                labelStyle: TextStyle(
                  color: _selectedType == 'out'
                      ? AppColors.field
                      : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (val) {
                  if (val) setState(() => _selectedType = 'out');
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Nominal Rupiah
        KTextField(
          controller: _amountController,
          label: 'Nominal Kas *',
          hint: '0',
          isRupiah: true,
          errorText: _amountError,
          autofocus: true,
        ),
        const SizedBox(height: AppSpacing.md),

        // Alasan Mutasi
        KTextField(
          controller: _reasonController,
          label: 'Alasan Mutasi *',
          hint: _selectedType == 'in'
              ? 'contoh: Tambahan uang kembalian'
              : 'contoh: Beli kantong kresek, galon air',
          errorText: _reasonError,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Tombol Simpan
        KButton(
          text: _selectedType == 'in'
              ? 'Simpan Kas Masuk'
              : 'Simpan Kas Keluar',
          variant: _selectedType == 'in'
              ? KButtonVariant.primary
              : KButtonVariant.secondary,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
