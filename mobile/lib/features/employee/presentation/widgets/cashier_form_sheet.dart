import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../data/models/employee_models.dart';
import '../controllers/employee_controller.dart';

/// Bottom sheet tambah/ubah kasir (POST /cashiers, PUT /cashiers/{id}).
class CashierFormSheet extends ConsumerStatefulWidget {
  const CashierFormSheet({super.key, this.existingCashier});

  final CashierModel? existingCashier;

  /// Mengembalikan temp_pin jika baru dibuat, atau null jika ubah / batal.
  static Future<({bool saved, String? tempPin})?> show(
    BuildContext context, {
    CashierModel? existingCashier,
  }) {
    return KBottomSheet.show<({bool saved, String? tempPin})>(
      context: context,
      title: existingCashier == null ? 'Tambah Kasir' : 'Ubah Data Kasir',
      blur: false,
      child: CashierFormSheet(existingCashier: existingCashier),
    );
  }

  @override
  ConsumerState<CashierFormSheet> createState() => _CashierFormSheetState();
}

class _CashierFormSheetState extends ConsumerState<CashierFormSheet> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();

  bool _isActive = true;
  bool _isSubmitting = false;
  String? _nameError;
  String? _usernameError;
  String? _generalError;

  bool get _isEdit => widget.existingCashier != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCashier;
    if (existing != null) {
      _nameController.text = existing.name;
      _usernameController.text = existing.username;
      _isActive = existing.isActive;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();

    setState(() {
      _nameError = name.isEmpty ? 'Nama kasir wajib diisi.' : null;
      _usernameError = (!_isEdit && username.isEmpty)
          ? 'Username kasir wajib diisi.'
          : null;
      _generalError = null;
    });

    if (_nameError != null || _usernameError != null) return;

    setState(() => _isSubmitting = true);
    try {
      final notifier = ref.read(employeeListControllerProvider.notifier);
      if (_isEdit) {
        await notifier.updateCashier(
          widget.existingCashier!.id,
          name: name,
          isActive: _isActive,
        );
        if (!mounted) return;
        Navigator.of(context).pop((saved: true, tempPin: null));
      } else {
        final tempPin = await notifier.createCashier(
          name: name,
          username: username,
        );
        if (!mounted) return;
        Navigator.of(context).pop((saved: true, tempPin: tempPin));
      }
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _nameError = e.firstErrorFor('name');
        _usernameError = e.firstErrorFor('username');
        if (_nameError == null && _usernameError == null) {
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
        _generalError = 'Gagal menyimpan data kasir.';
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
          if (_generalError != null) ...[
            Text(
              _generalError!,
              style: AppTextStyles.body.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          KTextField(
            controller: _nameController,
            label: 'Nama Kasir',
            hint: 'Masukkan nama lengkap kasir',
            errorText: _nameError,
            onChanged: (_) => setState(() => _nameError = null),
          ),
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _usernameController,
            label: 'Username',
            hint: 'Huruf kecil, angka, titik, atau _ (3-30 karakter)',
            enabled: !_isEdit,
            errorText: _usernameError,
            onChanged: (_) => setState(() => _usernameError = null),
          ),
          if (_isEdit) ...[
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Status Akun Aktif',
                style: AppTextStyles.bodyBold,
              ),
              subtitle: const Text(
                'Menonaktifkan akun akan mencabut sesi login kasir.',
                style: AppTextStyles.caption,
              ),
              value: _isActive,
              onChanged: _isSubmitting
                  ? null
                  : (v) => setState(() => _isActive = v),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          KButton(
            text: _isEdit ? 'Simpan Perubahan' : 'Simpan Kasir',
            variant: KButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
