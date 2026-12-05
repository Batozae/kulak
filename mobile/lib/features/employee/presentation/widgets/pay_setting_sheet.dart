import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../data/models/employee_models.dart';
import '../controllers/employee_controller.dart';

/// Bottom sheet ubah tarif upah & komisi kasir (PUT /cashiers/{id}/pay-setting).
class PaySettingSheet extends ConsumerStatefulWidget {
  const PaySettingSheet({
    super.key,
    required this.cashierId,
    this.currentSetting,
  });

  final int cashierId;
  final CashierPaySettingModel? currentSetting;

  static Future<bool?> show(
    BuildContext context, {
    required int cashierId,
    CashierPaySettingModel? currentSetting,
  }) {
    return KBottomSheet.show<bool>(
      context: context,
      title: 'Ubah Tarif Upah & Komisi',
      blur: false,
      child: PaySettingSheet(
        cashierId: cashierId,
        currentSetting: currentSetting,
      ),
    );
  }

  @override
  ConsumerState<PaySettingSheet> createState() => _PaySettingSheetState();
}

class _PaySettingSheetState extends ConsumerState<PaySettingSheet> {
  final _hourlyController = TextEditingController();
  final _commissionController = TextEditingController();

  DateTime _effectiveFrom = DateTime.now();
  bool _isSubmitting = false;
  String? _hourlyError;
  String? _commissionError;
  String? _dateError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    final cur = widget.currentSetting;
    if (cur != null) {
      _hourlyController.text = formatRupiahInput(cur.hourlyRate);
      _commissionController.text = cur.commissionPct.toString();
    } else {
      _hourlyController.text = '0';
      _commissionController.text = '0';
    }
  }

  @override
  void dispose() {
    _hourlyController.dispose();
    _commissionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _effectiveFrom,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _effectiveFrom = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final hourly = parseRupiahInput(_hourlyController.text);
    final commission = double.tryParse(
      _commissionController.text.trim().replaceAll(',', '.'),
    );

    setState(() {
      _hourlyError = (hourly == null || hourly < 0)
          ? 'Upah per jam harus bilangan bulat >= 0.'
          : null;
      _commissionError =
          (commission == null || commission < 0 || commission > 100)
          ? 'Komisi harus bernilai 0 hingga 100%.'
          : null;
      _dateError = null;
      _generalError = null;
    });

    if (_hourlyError != null || _commissionError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(paySettingActionControllerProvider.notifier)
          .updatePaySetting(
            widget.cashierId,
            hourlyRate: hourly!,
            commissionPct: commission!,
            effectiveFrom: DateFormat('yyyy-MM-dd').format(_effectiveFrom),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _hourlyError = e.firstErrorFor('hourly_rate');
        _commissionError = e.firstErrorFor('commission_pct');
        _dateError = e.firstErrorFor('effective_from');
        if (_hourlyError == null &&
            _commissionError == null &&
            _dateError == null) {
          _generalError = e.message;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _generalError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _generalError = 'Gagal menyimpan tarif upah.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Upah dihitung dari durasi shift, bukan absensi. Perubahan membuat baris tarif baru.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_generalError != null) ...[
            Text(
              _generalError!,
              style: AppTextStyles.body.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          KTextField(
            controller: _hourlyController,
            label: 'Upah per Jam (Rp)',
            isRupiah: true,
            errorText: _hourlyError,
            onChanged: (_) => setState(() => _hourlyError = null),
          ),
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _commissionController,
            label: 'Komisi (%)',
            hint: '0 - 100',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            errorText: _commissionError,
            onChanged: (_) => setState(() => _commissionError = null),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Berlaku Sejak', style: AppTextStyles.bodyBold),
          const SizedBox(height: AppSpacing.xs),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.field,
                errorText: _dateError,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
              ),
              child: Text(
                formatDate(_effectiveFrom),
                style: AppTextStyles.body,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KButton(
            text: 'Simpan Tarif',
            variant: KButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
