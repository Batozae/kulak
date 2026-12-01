import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/profile_models.dart';
import '../controllers/profile_controller.dart';

/// Halaman Profil Saya untuk Pemilik dan Kasir (/profile).
class MyProfilePage extends ConsumerStatefulWidget {
  const MyProfilePage({super.key});

  @override
  ConsumerState<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends ConsumerState<MyProfilePage> {
  final _nameController = TextEditingController();
  bool _hydrated = false;
  bool _isSubmitting = false;
  String? _nameError;
  String? _generalError;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _hydrate(MeProfileModel me) {
    if (_hydrated) return;
    _hydrated = true;
    _nameController.text = me.name;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final name = _nameController.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Nama wajib diisi.' : null;
      _generalError = null;
    });
    if (_nameError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(myProfileControllerProvider.notifier).updateMe(name: name);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _nameError = e.firstErrorFor('name');
        if (_nameError == null) {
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
        _generalError = 'Gagal menyimpan profil.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final meAsync = ref.watch(myProfileControllerProvider);

    return AppScaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: meAsync.when(
        loading: () => const StateView.loading(message: 'Memuat profil...'),
        error: (err, _) => StateView.error(
          message: err is ApiException ? err.message : 'Gagal memuat profil.',
          onRetry: () =>
              ref.read(myProfileControllerProvider.notifier).refresh(),
        ),
        data: (me) {
          _hydrate(me);
          final isCashier = me.role == 'cashier';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isCashier ? 'Kasir' : 'Pemilik Usaha',
                            style: AppTextStyles.sectionTitle,
                          ),
                          me.isActive
                              ? KBadge.success('Aktif')
                              : KBadge.danger('Nonaktif'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (me.email != null)
                        Text('Email: ${me.email}', style: AppTextStyles.caption),
                      if (me.username != null)
                        Text(
                          'Username: @${me.username}',
                          style: AppTextStyles.caption,
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                KCard(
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
                        label: 'Nama Lengkap',
                        hint: 'Masukkan nama lengkap',
                        errorText: _nameError,
                        onChanged: (_) => setState(() => _nameError = null),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      KButton(
                        text: 'Simpan Nama',
                        variant: KButtonVariant.primary,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),

                if (isCashier) ...[
                  const SizedBox(height: AppSpacing.md),
                  KCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    onTap: () => context.push('/profile/change-pin'),
                    child: const Row(
                      children: [
                        Icon(Icons.pin_outlined, color: AppColors.secondary),
                        SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ganti PIN', style: AppTextStyles.bodyBold),
                              Text(
                                'Ubah PIN 6 digit untuk login kasir',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
