import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../controllers/supplier_controller.dart';
import '../../data/models/supplier_model.dart';

/// Form Bottom Sheet untuk Tambah / Edit Supplier (Dokumen 05 Bagian 5).
class SupplierSheet extends ConsumerStatefulWidget {
  const SupplierSheet({super.key, this.supplier});

  final SupplierModel? supplier;

  static Future<void> show(BuildContext context, {SupplierModel? supplier}) {
    return KBottomSheet.show(
      context: context,
      title: supplier == null ? 'Tambah Supplier' : 'Edit Supplier',
      child: SupplierSheet(supplier: supplier),
    );
  }

  @override
  ConsumerState<SupplierSheet> createState() => _SupplierSheetState();
}

class _SupplierSheetState extends ConsumerState<SupplierSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _leadTimeController;

  String? _nameError;
  String? _phoneError;
  String? _leadTimeError;
  String? _generalError;
  bool _isLoading = false;

  bool get isEdit => widget.supplier != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.supplier?.name ?? '');
    _phoneController = TextEditingController(
      text: widget.supplier?.phone ?? '',
    );
    _leadTimeController = TextEditingController(
      text: widget.supplier?.leadTimeDays.toString() ?? '3',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _leadTimeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    setState(() {
      _nameError = null;
      _phoneError = null;
      _leadTimeError = null;
      _generalError = null;
    });

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final leadTimeText = _leadTimeController.text.trim();

    bool hasError = false;
    if (name.isEmpty) {
      _nameError = 'Nama supplier wajib diisi.';
      hasError = true;
    }

    int? leadTimeDays;
    if (leadTimeText.isNotEmpty) {
      leadTimeDays = int.tryParse(leadTimeText);
      if (leadTimeDays == null || leadTimeDays < 0) {
        _leadTimeError = 'Waktu tunggu harus angka positif.';
        hasError = true;
      }
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (isEdit) {
        await ref
            .read(supplierControllerProvider.notifier)
            .updateSupplier(
              widget.supplier!.id,
              name: name,
              phone: phone.isNotEmpty ? phone : null,
              leadTimeDays: leadTimeDays,
            );
      } else {
        await ref
            .read(supplierControllerProvider.notifier)
            .createSupplier(
              name: name,
              phone: phone.isNotEmpty ? phone : null,
              leadTimeDays: leadTimeDays,
            );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ValidationException catch (e) {
      setState(() {
        _nameError = e.firstErrorFor('name');
        _phoneError = e.firstErrorFor('phone');
        _leadTimeError = e.firstErrorFor('lead_time_days');
        if (_nameError == null &&
            _phoneError == null &&
            _leadTimeError == null) {
          _generalError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(
        () => _generalError = e.message.isNotEmpty
            ? e.message
            : 'Supplier tidak dapat diproses karena konflik data.',
      );
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(
        () => _generalError = 'Terjadi kesalahan. Silakan coba kembali.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Supplier',
      message:
          'Apakah Anda yakin ingin menghapus supplier "${widget.supplier!.name}"? Supplier yang terhubung ke produk tidak dapat dihapus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await ref
            .read(supplierControllerProvider.notifier)
            .deleteSupplier(widget.supplier!.id);
        if (mounted) Navigator.of(context).pop();
      } on ConflictException catch (e) {
        setState(() {
          _isLoading = false;
          _generalError = e.message.isNotEmpty ? e.message : 'Supplier tidak dapat dihapus karena masih digunakan oleh produk.';
        });
      } catch (e) {
        setState(() {
          _isLoading = false;
          _generalError = e is ApiException
              ? e.message
              : 'Gagal menghapus supplier.';
        });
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
        KTextField(
          controller: _nameController,
          label: 'Nama Supplier',
          hint: 'contoh: PT Sumber Makmur',
          errorText: _nameError,
          autofocus: true,
        ),
        const SizedBox(height: AppSpacing.md),
        KTextField(
          controller: _phoneController,
          label: 'Nomor Telepon (Opsional)',
          hint: '081234567890',
          keyboardType: TextInputType.phone,
          errorText: _phoneError,
        ),
        const SizedBox(height: AppSpacing.md),
        KTextField(
          controller: _leadTimeController,
          label: 'Waktu Tunggu Pengiriman (Hari)',
          hint: '3',
          keyboardType: TextInputType.number,
          errorText: _leadTimeError,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.xl),
        KButton(
          text: isEdit ? 'Simpan Perubahan' : 'Tambah Supplier',
          variant: KButtonVariant.primary,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
        if (isEdit) ...[
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.danger,
              size: 18,
            ),
            label: const Text(
              'Hapus Supplier',
              style: TextStyle(color: AppColors.danger),
            ),
            onPressed: _isLoading ? null : _handleDelete,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
