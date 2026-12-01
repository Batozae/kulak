import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/employee_models.dart';
import '../controllers/employee_controller.dart';
import '../widgets/cashier_form_sheet.dart';
import '../widgets/pay_setting_sheet.dart';
import '../widgets/temp_pin_dialog.dart';

/// Halaman detail kasir: edit data, reset PIN, nonaktifkan, dan tarif upah.
class CashierDetailPage extends ConsumerStatefulWidget {
  const CashierDetailPage({
    super.key,
    required this.cashierId,
  });

  final int cashierId;

  @override
  ConsumerState<CashierDetailPage> createState() => _CashierDetailPageState();
}

class _CashierDetailPageState extends ConsumerState<CashierDetailPage> {
  bool _isActionLoading = false;

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _editCashier(CashierModel cashier) async {
    final res = await CashierFormSheet.show(context, existingCashier: cashier);
    if (res != null && res.saved) {
      _showSnack('Data kasir berhasil diperbarui.');
    }
  }

  Future<void> _resetPin(CashierModel cashier) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Reset PIN Kasir?',
      message:
          'PIN lama milik ${cashier.name} akan dicabut dan sesi kasir yang sedang aktif akan keluar.',
      confirmLabel: 'Reset PIN',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isActionLoading = true);
    try {
      final tempPin = await ref
          .read(employeeListControllerProvider.notifier)
          .resetPin(cashier.id);
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      await TempPinDialog.show(
        context,
        title: 'PIN Sementara Baru',
        tempPin: tempPin,
      );
      ref.read(employeeListControllerProvider.notifier).clearTempPin();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnack(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnack('Gagal mereset PIN kasir.', isError: true);
    }
  }

  Future<void> _toggleActive(CashierModel cashier) async {
    final willDeactivate = cashier.isActive;
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: willDeactivate ? 'Nonaktifkan Kasir?' : 'Aktifkan Kasir?',
      message: willDeactivate
          ? 'Akun ${cashier.name} akan dinonaktifkan dan seluruh sesi login aktifnya akan dicabut.'
          : 'Akun ${cashier.name} akan diaktifkan kembali.',
      confirmLabel: willDeactivate ? 'Nonaktifkan' : 'Aktifkan',
      cancelLabel: 'Batal',
      isDestructive: willDeactivate,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isActionLoading = true);
    try {
      await ref
          .read(employeeListControllerProvider.notifier)
          .updateCashier(cashier.id, isActive: !cashier.isActive);
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnack(
        willDeactivate
            ? 'Kasir berhasil dinonaktifkan.'
            : 'Kasir berhasil diaktifkan.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnack(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnack('Gagal mengubah status kasir.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final employeesAsync = ref.watch(employeeListControllerProvider);
    final paySettingAsync = ref.watch(
      cashierPaySettingProvider(widget.cashierId),
    );

    final cashier = employeesAsync.value?.cashiers
        .where((c) => c.id == widget.cashierId)
        .firstOrNull;

    return AppScaffold(
      appBar: AppBar(title: const Text('Detail Kasir')),
      body: cashier == null
          ? const StateView.error(message: 'Data kasir tidak ditemukan.')
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cashier.name,
                                  style: AppTextStyles.screenTitle,
                                ),
                                Text(
                                  '@${cashier.username}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          cashier.isActive
                              ? KBadge.success('Aktif')
                              : KBadge.danger('Nonaktif'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: KButton(
                              text: 'Ubah Data',
                              icon: Icons.edit_outlined,
                              variant: KButtonVariant.secondary,
                              fullWidth: false,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _editCashier(cashier),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: KButton(
                              text: 'Reset PIN',
                              icon: Icons.lock_reset_outlined,
                              variant: KButtonVariant.secondary,
                              fullWidth: false,
                              isLoading: _isActionLoading,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _resetPin(cashier),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      KButton(
                        text: cashier.isActive
                            ? 'Nonaktifkan Kasir'
                            : 'Aktifkan Kasir',
                        icon: cashier.isActive
                            ? Icons.person_off_outlined
                            : Icons.person_outline,
                        variant: cashier.isActive
                            ? KButtonVariant.danger
                            : KButtonVariant.secondary,
                        onPressed: _isActionLoading
                            ? null
                            : () => _toggleActive(cashier),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Tarif Upah & Komisi
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tarif Upah & Komisi',
                            style: AppTextStyles.sectionTitle,
                          ),
                          KButton(
                            text: 'Ubah Tarif',
                            variant: KButtonVariant.secondary,
                            fullWidth: false,
                            onPressed: () async {
                              final saved = await PaySettingSheet.show(
                                context,
                                cashierId: cashier.id,
                                currentSetting: paySettingAsync.value,
                              );
                              if (saved == true) {
                                _showSnack('Tarif upah kasir diperbarui.');
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const Text(
                        'Upah dihitung dari durasi shift, bukan absensi.',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      paySettingAsync.when(
                        loading: () => const StateView.loading(
                          message: 'Memuat tarif upah...',
                        ),
                        error: (err, _) => StateView.error(
                          message: err is ApiException
                              ? err.message
                              : 'Gagal memuat tarif upah.',
                          onRetry: () => ref.invalidate(
                            cashierPaySettingProvider(cashier.id),
                          ),
                        ),
                        data: (setting) {
                          if (setting == null) {
                            return const Text(
                              'Belum ada tarif upah ditetapkan untuk kasir ini.',
                              style: AppTextStyles.body,
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Upah per Jam',
                                    style: AppTextStyles.body,
                                  ),
                                  MoneyText(
                                    amount: setting.hourlyRate,
                                    style: AppTextStyles.bodyBold,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Komisi Penjualan',
                                    style: AppTextStyles.body,
                                  ),
                                  Text(
                                    '${setting.commissionPct}%',
                                    style: AppTextStyles.bodyBold,
                                  ),
                                ],
                              ),
                              if (setting.effectiveFrom != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Berlaku Sejak',
                                      style: AppTextStyles.body,
                                    ),
                                    Text(
                                      formatDate(
                                        setting.effectiveFrom!.toLocal(),
                                      ),
                                      style: AppTextStyles.bodyBold,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
