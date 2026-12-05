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
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../../domain/entities/cash_movement_entity.dart';
import '../../domain/entities/shift_entity.dart';
import '../controllers/current_shift_controller.dart';
import '../widgets/cash_movement_sheet.dart';
import '../widgets/close_shift_sheet.dart';

/// Halaman utama manajemen Shift untuk Kasir (Dokumen 05 Bagian 4 & Dokumen 02 Bagian 4).
/// Mengelola alur buka shift, ringkasan shift aktif, mutasi kas, dan tutup shift (blind close).
class CashierShiftPage extends ConsumerStatefulWidget {
  const CashierShiftPage({super.key});

  @override
  ConsumerState<CashierShiftPage> createState() => _CashierShiftPageState();
}

class _CashierShiftPageState extends ConsumerState<CashierShiftPage> {
  final _openingCashController = TextEditingController();
  String? _openingCashError;
  String? _openGeneralError;
  bool _isOpening = false;

  @override
  void dispose() {
    _openingCashController.dispose();
    super.dispose();
  }

  Future<void> _handleOpenShift() async {
    if (_isOpening) return;

    setState(() {
      _openingCashError = null;
      _openGeneralError = null;
    });

    final text = _openingCashController.text.trim();
    final amount = parseRupiahInput(text);

    if (text.isEmpty || amount == null || amount < 0) {
      setState(
        () => _openingCashError =
            'Modal awal wajib diisi angka valid (minimal 0).',
      );
      return;
    }

    setState(() => _isOpening = true);

    try {
      await ref.read(currentShiftControllerProvider.notifier).openShift(amount);
      _openingCashController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shift kasir berhasil dibuka.')),
        );
      }
    } on ValidationException catch (e) {
      setState(() {
        _openingCashError = e.firstErrorFor('opening_cash');
        if (_openingCashError == null) {
          _openGeneralError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(() => _openGeneralError = e.message);
    } on ApiException catch (e) {
      setState(() => _openGeneralError = e.message);
    } catch (_) {
      setState(
        () => _openGeneralError =
            'Terjadi kesalahan sistem. Silakan coba kembali.',
      );
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shiftState = ref.watch(currentShiftControllerProvider);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Shift Kasir'),
        actions: [
          const NotificationBellButton(),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Status',
            onPressed: () =>
                ref.read(currentShiftControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: shiftState.when(
        loading: () =>
            const StateView.loading(message: 'Memeriksa status shift kasir...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat status shift.',
          onRetry: () =>
              ref.read(currentShiftControllerProvider.notifier).refresh(),
        ),
        data: (shift) {
          if (shift == null) {
            return _buildOpenShiftForm();
          }
          return _buildActiveShiftView(shift);
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. TAMPILAN TIDAK ADA SHIFT TERBUKA: FORM BUKA SHIFT
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildOpenShiftForm() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.secondaryTint,
                child: Icon(
                  Icons.storefront_outlined,
                  size: 36,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Buka Shift Kasir Baru',
                style: AppTextStyles.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Masukkan jumlah modal kas awal di laci kasir untuk mulai bertransaksi hari ini.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),

              if (_openGeneralError != null) ...[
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
                          _openGeneralError!,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              KTextField(
                controller: _openingCashController,
                label: 'Modal Kas Awal *',
                hint: '0',
                isRupiah: true,
                errorText: _openingCashError,
                autofocus: true,
                onSubmitted: (_) => _handleOpenShift(),
              ),
              const SizedBox(height: AppSpacing.xl),

              KButton(
                text: 'Buka Shift Sekarang',
                variant: KButtonVariant.primary,
                isLoading: _isOpening,
                onPressed: _isOpening ? null : _handleOpenShift,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. TAMPILAN SHIFT TERBUKA: RINGKASAN, AKSI, & DAFTAR MUTASI KAS
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildActiveShiftView(ShiftEntity shift) {
    final movementsAsync = ref.watch(currentShiftMovementsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(currentShiftControllerProvider.notifier).refresh();
        ref.invalidate(currentShiftMovementsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Kartu Ringkasan Shift Aktif
          KCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 20,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Shift #${shift.id}',
                          style: AppTextStyles.sectionTitle,
                        ),
                      ],
                    ),
                    KBadge.success('Shift Aktif'),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Waktu Buka',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            shift.openedAt != null
                                ? formatDateTime(shift.openedAt!)
                                : '-',
                            style: AppTextStyles.bodyBold,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Modal Awal',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 2),
                          MoneyText(
                            amount: shift.openingCash,
                            style: AppTextStyles.sectionTitle.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Ringkasan pergerakan kas jika tersedia dari backend
                if (shift.summary != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Penjualan Tunai', style: AppTextStyles.caption),
                      MoneyText(
                        amount: shift.summary!.cashSales,
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Kas Masuk', style: AppTextStyles.caption),
                      MoneyText(
                        amount: shift.summary!.cashIn,
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Kas Keluar', style: AppTextStyles.caption),
                      MoneyText(
                        amount: shift.summary!.cashOut,
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Tombol Aksi Kasir (Tambah Mutasi Kas & Tutup Shift)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: KButton(
                  text: 'Kas Masuk/Keluar',
                  variant: KButtonVariant.primary,
                  icon: Icons.payments_outlined,
                  onPressed: () => CashMovementSheet.show(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: KButton(
                  text: 'Tutup Shift',
                  variant: KButtonVariant.danger,
                  icon: Icons.lock_clock_outlined,
                  onPressed: () => CloseShiftSheet.show(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Judul Seksi Riwayat Mutasi Kas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mutasi Kas Shift Ini',
                style: AppTextStyles.sectionTitle,
              ),
              Text(
                'Kas masuk, Kas keluar & Penjualan',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Daftar Mutasi Kas Masuk / Keluar
          movementsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat mutasi kas.',
                onRetry: () => ref.invalidate(currentShiftMovementsProvider),
              ),
            ),
            data: (movements) {
              if (movements.isEmpty) {
                return StateView.empty(
                  message:
                      'Belum ada mutasi kas masuk atau keluar pada shift ini.',
                  icon: Icons.receipt_long_outlined,
                  action: KButton(
                    text: 'Catat Mutasi Kas',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () => CashMovementSheet.show(context),
                  ),
                );
              }

              final sortedMovements = [...movements]
                ..sort((a, b) {
                  if (a.createdAt == null && b.createdAt == null) return 0;
                  if (a.createdAt == null) return 1;
                  if (b.createdAt == null) return -1;
                  return b.createdAt!.compareTo(a.createdAt!);
                });

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedMovements.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final m = sortedMovements[index];
                  return _buildMovementCard(m);
                },
              );
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildMovementCard(CashMovementEntity movement) {
    Color typeColor;
    IconData typeIcon;
    String sign;

    switch (movement.type) {
      case 'in':
        typeColor = AppColors.secondary;
        typeIcon = Icons.arrow_downward_rounded;
        sign = '+';
        break;
      case 'sale':
        typeColor = AppColors.success;
        typeIcon = Icons.point_of_sale_rounded;
        sign = '+';
        break;
      case 'out':
        typeColor = AppColors.danger;
        typeIcon = Icons.arrow_upward_rounded;
        sign = '-';
        break;
      case 'refund':
        typeColor = AppColors.danger;
        typeIcon = Icons.undo_rounded;
        sign = '-';
        break;
      default:
        typeColor = AppColors.textMuted;
        typeIcon = Icons.swap_horiz_rounded;
        sign = '';
    }

    return KCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: typeColor.withValues(alpha: 0.12),
            child: Icon(typeIcon, size: 18, color: typeColor),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xs,
                  runSpacing: 2,
                  children: [
                    Text(movement.typeLabel, style: AppTextStyles.bodyBold),
                    if (movement.createdAt != null)
                      Text(
                        formatDateTime(movement.createdAt!),
                        style: AppTextStyles.caption,
                      ),
                  ],
                ),
                if (movement.reason != null && movement.reason!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    movement.reason!,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.text,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$sign${formatRupiah(movement.amount)}',
            style: AppTextStyles.bodyBold.copyWith(color: typeColor),
          ),
        ],
      ),
    );
  }
}
