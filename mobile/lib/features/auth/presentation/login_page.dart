import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/k_button.dart';
import '../../../core/widgets/k_card.dart';
import '../../../core/widgets/k_logo.dart';
import '../../../core/widgets/k_text_field.dart';
import 'auth_controller.dart';

/// Halaman login terpadu dengan dua tab: Pemilik dan Kasir (Fase 5).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Form Pemilik
  final _ownerEmailController = TextEditingController();
  final _ownerPasswordController = TextEditingController();
  String? _ownerEmailClientError;
  String? _ownerPasswordClientError;

  // Form Kasir
  final _cashierUsernameController = TextEditingController();
  final _cashierPinController = TextEditingController();
  String? _cashierUsernameClientError;
  String? _cashierPinClientError;

  String? _generalError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _ownerEmailController.dispose();
    _ownerPasswordController.dispose();
    _cashierUsernameController.dispose();
    _cashierPinController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  void _clearErrors() {
    setState(() {
      _ownerEmailClientError = null;
      _ownerPasswordClientError = null;
      _cashierUsernameClientError = null;
      _cashierPinClientError = null;
      _generalError = null;
    });
  }

  Future<void> _submitOwner() async {
    _clearErrors();
    final email = _ownerEmailController.text.trim();
    final password = _ownerPasswordController.text;

    bool hasError = false;
    if (email.isEmpty) {
      _ownerEmailClientError = 'Email wajib diisi.';
      hasError = true;
    } else if (!_isValidEmail(email)) {
      _ownerEmailClientError = 'Format email tidak valid.';
      hasError = true;
    }

    if (password.isEmpty) {
      _ownerPasswordClientError = 'Kata sandi wajib diisi.';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    await ref.read(authControllerProvider.notifier).loginOwner(email, password);
    _handleResult();
  }

  Future<void> _submitCashier() async {
    _clearErrors();
    final username = _cashierUsernameController.text.trim();
    final pin = _cashierPinController.text.trim();

    bool hasError = false;
    if (username.isEmpty) {
      _cashierUsernameClientError = 'Username kasir wajib diisi.';
      hasError = true;
    }

    if (pin.isEmpty) {
      _cashierPinClientError = 'PIN kasir wajib diisi.';
      hasError = true;
    } else if (pin.length != 6 || int.tryParse(pin) == null) {
      _cashierPinClientError = 'PIN harus terdiri dari 6 digit angka.';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    await ref.read(authControllerProvider.notifier).loginCashier(username, pin);
    _handleResult();
  }

  void _handleResult() {
    final state = ref.read(authControllerProvider);
    if (state.hasError) {
      final error = state.error;
      setState(() {
        if (error is ValidationException) {
          _ownerEmailClientError = error.firstErrorFor('email');
          _ownerPasswordClientError = error.firstErrorFor('password');
          _cashierUsernameClientError = error.firstErrorFor('username');
          _cashierPinClientError = error.firstErrorFor('pin');
          if (error.fieldErrors.isEmpty) {
            _generalError = error.message;
          }
        } else if (error is UnauthorizedException) {
          _generalError = 'Data login tidak sesuai. Silakan periksa kembali.';
        } else if (error is NetworkException) {
          _generalError =
              'Tidak dapat terhubung ke server. Periksa jaringan Anda.';
        } else if (error is ApiException) {
          _generalError = error.message;
        } else {
          _generalError = 'Terjadi kesalahan sistem. Silakan coba sesaat lagi.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return AppScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: KLogo(size: 56, withWordmark: true)),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Kasir yang tahu kapan harus belanja ulang',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Tab Selector Pemilik vs Kasir
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
                  border: Border.all(color: AppColors.outline, width: 1),
                ),
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: AppColors.transparent,
                  splashBorderRadius: BorderRadius.circular(
                    AppSpacing.radiusButton - 2,
                  ),
                  indicator: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusButton - 2,
                    ),
                  ),
                  labelColor: AppColors.field,
                  unselectedLabelColor: AppColors.text,
                  labelStyle: AppTextStyles.button.copyWith(fontSize: 14),
                  unselectedLabelStyle: AppTextStyles.bodyBold.copyWith(
                    fontSize: 14,
                  ),
                  tabs: const [
                    Tab(height: 44, text: 'Pemilik Usaha'),
                    Tab(height: 44, text: 'Kasir'),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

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

              // Form Sesuai Tab
              SizedBox(
                height: 320,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Tab 1: Pemilik
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KTextField(
                          controller: _ownerEmailController,
                          label: 'Email Pemilik',
                          hint: 'nama@usaha.com',
                          keyboardType: TextInputType.emailAddress,
                          errorText: _ownerEmailClientError,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        KTextField(
                          controller: _ownerPasswordController,
                          label: 'Kata Sandi',
                          hint: 'Minimal 8 karakter',
                          obscureText: true,
                          errorText: _ownerPasswordClientError,
                          onSubmitted: (_) => _submitOwner(),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        KButton(
                          text: 'Masuk sebagai Pemilik',
                          variant: KButtonVariant.primary,
                          isLoading: isLoading,
                          onPressed: _submitOwner,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: TextButton(
                            onPressed: () => context.push('/register'),
                            child: const Text(
                              'Belum punya akun? Daftar Usaha Baru',
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Tab 2: Kasir
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KTextField(
                          controller: _cashierUsernameController,
                          label: 'Username Kasir',
                          hint: 'Masukkan username kasir',
                          errorText: _cashierUsernameClientError,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        KTextField(
                          controller: _cashierPinController,
                          label: 'PIN Kasir (6 Digit)',
                          isPin: true,
                          maxLength: 6,
                          errorText: _cashierPinClientError,
                          onSubmitted: (_) => _submitCashier(),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        KButton(
                          text: 'Masuk sebagai Kasir',
                          variant: KButtonVariant.primary,
                          isLoading: isLoading,
                          onPressed: _submitCashier,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
