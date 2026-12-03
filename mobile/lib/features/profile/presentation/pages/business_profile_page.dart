import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/profile_models.dart';
import '../controllers/profile_controller.dart';

/// Halaman Profil Usaha khusus Pemilik (/business-profile).
class BusinessProfilePage extends ConsumerStatefulWidget {
  const BusinessProfilePage({super.key});

  @override
  ConsumerState<BusinessProfilePage> createState() =>
      _BusinessProfilePageState();
}

class _BusinessProfilePageState extends ConsumerState<BusinessProfilePage> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _hydrated = false;
  bool _isSubmitting = false;
  String? _nameError;
  String? _addressError;
  String? _phoneError;
  String? _generalError;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _hydrate(BusinessModel b) {
    if (_hydrated) return;
    _hydrated = true;
    _nameController.text = b.name;
    _addressController.text = b.address ?? '';
    _phoneController.text = b.phone ?? '';
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final name = _nameController.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Nama usaha wajib diisi.' : null;
      _addressError = null;
      _phoneError = null;
      _generalError = null;
    });
    if (_nameError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(businessControllerProvider.notifier)
          .updateBusiness(
            name: name,
            address: _addressController.text,
            phone: _phoneController.text,
          );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil usaha berhasil diperbarui.')),
      );
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _nameError = e.firstErrorFor('name');
        _addressError = e.firstErrorFor('address');
        _phoneError = e.firstErrorFor('phone');
        if (_nameError == null &&
            _addressError == null &&
            _phoneError == null) {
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
        _generalError = 'Gagal menyimpan profil usaha.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final businessAsync = ref.watch(businessControllerProvider);

    return AppScaffold(
      appBar: AppBar(title: const Text('Profil Usaha')),
      body: businessAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat profil usaha...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat profil usaha.',
          onRetry: () =>
              ref.read(businessControllerProvider.notifier).refresh(),
        ),
        data: (business) {
          _hydrate(business);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: KCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_generalError != null) ...[
                    Text(
                      _generalError!,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  KTextField(
                    controller: _nameController,
                    label: 'Nama Usaha',
                    hint: 'Contoh: Toko Sembako Berkah',
                    errorText: _nameError,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KTextField(
                    controller: _addressController,
                    label: 'Alamat Usaha (Opsional)',
                    hint: 'Masukkan alamat lengkap usaha',
                    maxLines: 3,
                    errorText: _addressError,
                    onChanged: (_) => setState(() => _addressError = null),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KTextField(
                    controller: _phoneController,
                    label: 'Telepon Usaha (Opsional)',
                    hint: 'Contoh: 081234567890',
                    keyboardType: TextInputType.phone,
                    errorText: _phoneError,
                    onChanged: (_) => setState(() => _phoneError = null),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  KButton(
                    text: 'Simpan Profil Usaha',
                    variant: KButtonVariant.primary,
                    isLoading: _isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
