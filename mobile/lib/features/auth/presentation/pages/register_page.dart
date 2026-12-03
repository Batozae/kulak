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
import '../../../../core/widgets/k_logo.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../auth_controller.dart';

/// Halaman pendaftaran pemilik usaha dan verifikasi OTP email (Dokumen 02 Bagian 4).
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  bool _isOtpStep = false;
  bool _isLoading = false;

  // Form Registrasi
  final _businessNameController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();

  // Field errors
  String? _businessNameError;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _passwordConfirmationError;

  // Form OTP
  final _otpController = TextEditingController();
  String? _otpError;
  String? _generalError;
  String? _successMessage;

  @override
  void dispose() {
    _businessNameController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmationController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  void _clearErrors() {
    setState(() {
      _businessNameError = null;
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _passwordConfirmationError = null;
      _otpError = null;
      _generalError = null;
      _successMessage = null;
    });
  }

  Future<void> _submitRegister() async {
    _clearErrors();
    final businessName = _businessNameController.text.trim();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final passwordConfirmation = _passwordConfirmationController.text;

    bool hasError = false;
    if (businessName.isEmpty) {
      _businessNameError = 'Nama usaha wajib diisi.';
      hasError = true;
    }

    if (name.isEmpty) {
      _nameError = 'Nama pemilik wajib diisi.';
      hasError = true;
    }

    if (email.isEmpty) {
      _emailError = 'Email wajib diisi.';
      hasError = true;
    } else if (!_isValidEmail(email)) {
      _emailError = 'Format email tidak valid.';
      hasError = true;
    }

    if (password.isEmpty) {
      _passwordError = 'Kata sandi wajib diisi.';
      hasError = true;
    } else if (password.length < 8) {
      _passwordError = 'Kata sandi minimal 8 karakter.';
      hasError = true;
    }

    if (passwordConfirmation.isEmpty) {
      _passwordConfirmationError = 'Konfirmasi kata sandi wajib diisi.';
      hasError = true;
    } else if (password != passwordConfirmation) {
      _passwordConfirmationError = 'Konfirmasi kata sandi tidak cocok.';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);
    try {
      final msg = await ref
          .read(authControllerProvider.notifier)
          .registerOwner(
            businessName: businessName,
            name: name,
            email: email,
            password: password,
            passwordConfirmation: passwordConfirmation,
          );
      setState(() {
        _isOtpStep = true;
        _successMessage = msg;
      });
    } on ValidationException catch (e) {
      setState(() {
        _businessNameError = e.firstErrorFor('business_name');
        _nameError = e.firstErrorFor('name');
        _emailError = e.firstErrorFor('email');
        _passwordError = e.firstErrorFor('password');
        _passwordConfirmationError = e.firstErrorFor('password_confirmation');
        if (e.fieldErrors.isEmpty) {
          _generalError = e.message;
        }
      });
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(
        () => _generalError = 'Terjadi kesalahan sistem. Silakan coba kembali.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitOtp() async {
    _clearErrors();
    final email = _emailController.text.trim();
    final code = _otpController.text.trim();

    if (code.isEmpty) {
      setState(() => _otpError = 'Kode OTP wajib diisi.');
      return;
    }
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => _otpError = 'Kode OTP harus berupa 6 digit angka.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(authControllerProvider.notifier).verifyOtp(email, code);
      final authState = ref.read(authControllerProvider);
      if (authState.hasError) {
        final error = authState.error;
        if (error is ValidationException) {
          _otpError = error.firstErrorFor('code') ?? error.message;
        } else if (error is ApiException) {
          _generalError = error.message;
        } else {
          _generalError = 'Verifikasi gagal. Pastikan kode OTP sesuai.';
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    _clearErrors();
    final email = _emailController.text.trim();
    setState(() => _isLoading = true);
    try {
      final msg = await ref
          .read(authControllerProvider.notifier)
          .resendOtp(email);
      setState(() => _successMessage = msg);
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(() => _generalError = 'Gagal mengirim ulang kode OTP.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: Text(_isOtpStep ? 'Verifikasi OTP' : 'Daftar Usaha Baru'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_isOtpStep) {
              setState(() {
                _isOtpStep = false;
                _clearErrors();
              });
            } else {
              context.pop();
            }
          },
        ),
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
              const Center(child: KLogo(size: 48, withWordmark: true)),
              const SizedBox(height: AppSpacing.lg),

              if (_successMessage != null) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _successMessage!,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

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

              if (!_isOtpStep) ...[
                // Langkah 1: Form Registrasi
                KTextField(
                  controller: _businessNameController,
                  label: 'Nama Usaha / Toko',
                  hint: 'contoh: Toko Maju Jaya',
                  errorText: _businessNameError,
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _nameController,
                  label: 'Nama Pemilik',
                  hint: 'contoh: Budi Setiawan',
                  errorText: _nameError,
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'nama@usaha.com',
                  keyboardType: TextInputType.emailAddress,
                  errorText: _emailError,
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _passwordController,
                  label: 'Kata Sandi',
                  hint: 'Minimal 8 karakter',
                  obscureText: true,
                  errorText: _passwordError,
                ),
                const SizedBox(height: AppSpacing.md),
                KTextField(
                  controller: _passwordConfirmationController,
                  label: 'Konfirmasi Kata Sandi',
                  hint: 'Ulangi kata sandi di atas',
                  obscureText: true,
                  errorText: _passwordConfirmationError,
                  onSubmitted: (_) => _submitRegister(),
                ),
                const SizedBox(height: AppSpacing.xl),
                KButton(
                  text: 'Daftar & Kirim OTP',
                  variant: KButtonVariant.primary,
                  isLoading: _isLoading,
                  onPressed: _submitRegister,
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Sudah punya akun? Masuk di sini'),
                  ),
                ),
              ] else ...[
                // Langkah 2: Form Verifikasi OTP
                Text(
                  'Masukkan 6 digit kode OTP yang telah dikirim ke ${_emailController.text}.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                KTextField(
                  controller: _otpController,
                  label: 'Kode OTP (6 Digit)',
                  isPin: true,
                  maxLength: 6,
                  errorText: _otpError,
                  onSubmitted: (_) => _submitOtp(),
                ),
                const SizedBox(height: AppSpacing.xl),
                KButton(
                  text: 'Verifikasi & Mulai',
                  variant: KButtonVariant.primary,
                  isLoading: _isLoading,
                  onPressed: _submitOtp,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _isLoading ? null : _resendOtp,
                      child: const Text('Kirim Ulang Kode OTP'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
