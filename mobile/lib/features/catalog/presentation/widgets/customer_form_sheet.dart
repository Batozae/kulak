import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../transaction/domain/entities/customer.dart';
import '../../../transaction/presentation/controllers/customer_controller.dart';

/// Sheet tambah/ubah pelanggan untuk Pemilik (memakai ulang customerControllerProvider).
class CustomerFormSheet extends ConsumerStatefulWidget {
  final Customer? customer;

  const CustomerFormSheet({super.key, this.customer});

  static Future<bool?> show(BuildContext context, {Customer? customer}) {
    return KBottomSheet.show<bool>(
      context: context,
      title: customer == null ? 'Tambah pelanggan' : 'Ubah pelanggan',
      child: CustomerFormSheet(customer: customer),
    );
  }

  @override
  ConsumerState<CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends ConsumerState<CustomerFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _isSubmitting = false;
  Map<String, String> _fieldErrors = const {};
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?.name ?? '');
    _phoneController = TextEditingController(
      text: widget.customer?.phone ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _fieldErrors = const {};
      _generalError = null;
    });

    try {
      final notifier = ref.read(customerControllerProvider.notifier);
      if (widget.customer == null) {
        await notifier.createCustomer(
          name: _nameController.text,
          phone: _phoneController.text,
        );
      } else {
        await notifier.updateCustomer(
          widget.customer!.id,
          name: _nameController.text,
          phone: _phoneController.text,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ValidationException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      e.fieldErrors.forEach((key, messages) {
        if (messages.isNotEmpty) {
          mapped[key] = messages.first;
        }
      });
      setState(() {
        _isSubmitting = false;
        _fieldErrors = mapped;
        _generalError = mapped.isEmpty ? e.message : null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _generalError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _generalError = 'Gagal menyimpan pelanggan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_generalError != null) ...[
            Text(
              _generalError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Nama pelanggan',
              errorText: _fieldErrors['name'],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Nomor telepon',
              hintText: 'Contoh: 08123456789',
              errorText: _fieldErrors['phone'],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KButton(
            text: 'Simpan',
            variant: KButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
