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
import '../../../../core/widgets/state_view.dart';
import '../../domain/entities/customer.dart';
import '../controllers/customer_controller.dart';

/// Bottom sheet pemilih dan pembuat pelanggan opsional untuk transaksi kasir.
class CustomerPickerSheet extends ConsumerStatefulWidget {
  const CustomerPickerSheet({super.key, this.selectedCustomer});

  final Customer? selectedCustomer;

  static Future<({bool changed, Customer? customer})?> show(
    BuildContext context, {
    Customer? selectedCustomer,
  }) {
    return KBottomSheet.show<({bool changed, Customer? customer})>(
      context: context,
      title: 'Pilih Pelanggan',
      blur: false,
      child: CustomerPickerSheet(selectedCustomer: selectedCustomer),
    );
  }

  @override
  ConsumerState<CustomerPickerSheet> createState() =>
      _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends ConsumerState<CustomerPickerSheet> {
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isCreating = false;
  bool _isSubmitting = false;
  String _filterQuery = '';
  String? _nameError;
  String? _phoneError;
  String? _generalError;

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitNewCustomer() async {
    if (_isSubmitting) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    setState(() {
      _nameError = name.isEmpty ? 'Nama pelanggan wajib diisi.' : null;
      _phoneError = phone.isEmpty ? 'Nomor telepon wajib diisi.' : null;
      _generalError = null;
    });

    if (_nameError != null || _phoneError != null) return;

    setState(() => _isSubmitting = true);
    try {
      final created = await ref
          .read(customerControllerProvider.notifier)
          .createCustomer(name: name, phone: phone);
      if (!mounted) return;
      Navigator.of(context).pop((changed: true, customer: created));
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _nameError = e.firstErrorFor('name');
        _phoneError = e.firstErrorFor('phone');
        if (_nameError == null && _phoneError == null) {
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
        _generalError = 'Gagal menyimpan pelanggan baru.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCreating) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_generalError != null) ...[
            Text(
              _generalError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          KTextField(
            controller: _nameController,
            label: 'Nama Pelanggan',
            hint: 'Masukkan nama pelanggan',
            errorText: _nameError,
            autofocus: true,
          ),
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _phoneController,
            label: 'Nomor Telepon',
            hint: 'Contoh: 081234567890',
            keyboardType: TextInputType.phone,
            errorText: _phoneError,
            onSubmitted: (_) => _submitNewCustomer(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: KButton(
                  text: 'Kembali',
                  variant: KButtonVariant.secondary,
                  fullWidth: false,
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() {
                          _isCreating = false;
                          _nameError = null;
                          _phoneError = null;
                          _generalError = null;
                        }),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: KButton(
                  text: 'Simpan',
                  variant: KButtonVariant.primary,
                  fullWidth: false,
                  isLoading: _isSubmitting,
                  onPressed: _submitNewCustomer,
                ),
              ),
            ],
          ),
        ],
      );
    }

    final customersAsync = ref.watch(customerControllerProvider);

    return SizedBox(
      height: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: KTextField(
                  controller: _searchController,
                  hint: 'Cari nama atau nomor telepon...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textMuted,
                  ),
                  onChanged: (val) => setState(() => _filterQuery = val.trim()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              KButton(
                text: 'Baru',
                icon: Icons.person_add_outlined,
                variant: KButtonVariant.secondary,
                fullWidth: false,
                onPressed: () => setState(() => _isCreating = true),
              ),
            ],
          ),
          if (widget.selectedCustomer != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: KButton(
                text: 'Hapus Pilihan Pelanggan',
                variant: KButtonVariant.text,
                fullWidth: false,
                onPressed: () =>
                    Navigator.of(context).pop((changed: true, customer: null)),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: customersAsync.when(
              loading: () => const StateView.loading(
                message: 'Memuat daftar pelanggan...',
              ),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat daftar pelanggan.',
                onRetry: () =>
                    ref.read(customerControllerProvider.notifier).refresh(),
              ),
              data: (customers) {
                final q = _filterQuery.toLowerCase();
                final filtered = q.isEmpty
                    ? customers
                    : customers
                          .where(
                            (c) =>
                                c.name.toLowerCase().contains(q) ||
                                c.phone.toLowerCase().contains(q),
                          )
                          .toList();

                if (filtered.isEmpty) {
                  return StateView.empty(
                    message: q.isEmpty
                        ? 'Belum ada data pelanggan tersimpan.'
                        : 'Pelanggan "$q" tidak ditemukan.',
                    icon: Icons.people_outline,
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    final isSelected =
                        widget.selectedCustomer?.id == customer.id;
                    return KCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      onTap: () =>
                          Navigator.of(context)
                              .pop((changed: true, customer: customer)),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  style: AppTextStyles.bodyBold,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  customer.phone,
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              color: AppColors.secondary,
                              size: 20,
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
