import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../auth_controller.dart';

/// Halaman wajib ganti PIN untuk peran kasir saat pertama kali login (Dokumen 05 Bagian 4).
class ChangePinPage extends ConsumerStatefulWidget {
  const ChangePinPage({super.key});

  @override
  ConsumerState<ChangePinPage> createState() => _ChangePinPageState();
}

class _ChangePinPageState extends ConsumerState<ChangePinPage> {
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  String? _currentPinError;
  String? _newPinError;
  String? _confirmPinError;
  String? _generalError;

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    setState(() {
      _currentPinError = null;
      _newPinError = null;
      _confirmPinError = null;
      _generalError = null;
    });
  }

  Future<void> _submitChangePin() async {
    // Kunci tombol saat sedang loading: satu permintaan per klik
    if (ref.read(authControllerProvider).isLoading) return;

    _clearErrors();
    final currentPin = _currentPinController.text.trim();
    final pin = _newPinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    bool hasError = false;

    if (currentPin.isEmpty) {
      _currentPinError = 'PIN saat ini wajib diisi.';
      hasError = true;
    } else if (currentPin.length != 6 || int.tryParse(currentPin) == null) {
      _currentPinError = 'PIN saat ini harus 6 digit angka.';
      hasError = true;
    }

    if (pin.isEmpty) {
      _newPinError = 'PIN baru wajib diisi.';
      hasError = true;
    } else if (pin.length != 6 || int.tryParse(pin) == null) {
      _newPinError = 'PIN baru harus 6 digit angka.';
      hasError = true;
    }

    if (confirmPin.isEmpty) {
      _confirmPinError = 'Konfirmasi PIN wajib diisi.';
      hasError = true;
    } else if (pin != confirmPin) {
      _confirmPinError = 'Konfirmasi PIN tidak cocok.';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .updatePin(
          currentPin: currentPin,
          pin: pin,
          pinConfirmation: confirmPin,
        );

    final state = ref.read(authControllerProvider);
    if (state.hasError) {
      final error = state.error;
      setState(() {
        if (error is ValidationException) {
          _currentPinError = error.firstErrorFor('current_pin');
          _newPinError = error.firstErrorFor('pin');
          _confirmPinError = error.firstErrorFor('pin_confirmation');
          if (error.fieldErrors.isEmpty ||
              (_currentPinError == null &&
                  _newPinError == null &&
                  _confirmPinError == null)) {
            _generalError = error.message;
          }
        } else if (error is RateLimitException) {
          _generalError = error.message;
        } else if (error is ApiException) {
          _generalError = error.message;
        } else {
          _generalError = 'Gagal memperbarui PIN. Silakan coba kembali.';
        }
      });
    } else if (mounted) {
      context.go('/pos');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Wajib Ganti PIN'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: isLoading
                ? null
                : () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.lock_reset_outlined,
                size: 56,
                color: AppColors.secondary,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Demi keamanan, Anda wajib mengganti PIN awal kasir sebelum dapat mulai bertransaksi.',
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),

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
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              KTextField(
                controller: _currentPinController,
                label: 'PIN Saat Ini (6 Digit)',
                isPin: true,
                maxLength: 6,
                errorText: _currentPinError,
              ),
              const SizedBox(height: AppSpacing.md),
              KTextField(
                controller: _newPinController,
                label: 'PIN Baru (6 Digit)',
                isPin: true,
                maxLength: 6,
                errorText: _newPinError,
              ),
              const SizedBox(height: AppSpacing.md),
              KTextField(
                controller: _confirmPinController,
                label: 'Konfirmasi PIN Baru',
                isPin: true,
                maxLength: 6,
                errorText: _confirmPinError,
                onSubmitted: (_) => _submitChangePin(),
              ),
              const SizedBox(height: AppSpacing.xl),
              KButton(
                text: 'Simpan PIN & Lanjutkan',
                variant: KButtonVariant.primary,
                isLoading: isLoading,
                onPressed: isLoading ? null : _submitChangePin,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: isLoading
                      ? null
                      : () =>
                            ref.read(authControllerProvider.notifier).logout(),
                  child: const Text('Batal & Keluar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
