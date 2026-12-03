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
import '../../data/shift_repository_impl.dart';
import '../../domain/entities/cash_movement_entity.dart';
import '../../domain/entities/shift_entity.dart';
import '../controllers/owner_shift_controller.dart';
import '../widgets/force_close_dialog.dart';

final shiftDetailProvider = FutureProvider.autoDispose.family<ShiftEntity, int>(
  (ref, id) async {
    final repo = ref.watch(shiftRepositoryProvider);
    return await repo.getShiftDetail(id);
  },
);

final shiftMovementsProvider = FutureProvider.autoDispose
    .family<List<CashMovementEntity>, int>((ref, id) async {
      final repo = ref.watch(shiftRepositoryProvider);
      return await repo.getCashMovements(id);
    });

/// Halaman Rincian Shift untuk Pemilik Usaha (Dokumen 05 Bagian 4 & Dokumen 02 Bagian 4).
class OwnerShiftDetailPage extends ConsumerWidget {
  const OwnerShiftDetailPage({super.key, required this.shiftId});

  final int shiftId;

  Future<void> _handleForceClose(BuildContext context, WidgetRef ref) async {
    // 1. Tampilkan konfirmasi awal menggunakan KConfirmDialog
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Tutup Paksa Shift',
      message:
          'Apakah Anda yakin ingin menutup paksa shift #$shiftId? Anda akan diminta memasukkan alasan penutupan.',
      confirmLabel: 'Lanjutkan',
      isDestructive: true,
      icon: Icons.warning_amber_rounded,
    );

    if (confirmed != true || !context.mounted) return;

    // 2. Minta alasan/catatan penutupan wajib
    final result = await ForceCloseDialog.show(
      context: context,
      shiftId: shiftId,
    );

    if (result == null || !context.mounted) return;

    try {
      await ref
          .read(ownerShiftControllerProvider.notifier)
          .forceCloseShift(
            shiftId,
            closeNote: result.closeNote,
            countedCash: result.countedCash,
          );

      ref.invalidate(shiftDetailProvider(shiftId));
      ref.invalidate(shiftMovementsProvider(shiftId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shift #$shiftId berhasil ditutup paksa.')),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menutup paksa shift.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftAsync = ref.watch(shiftDetailProvider(shiftId));
    final movementsAsync = ref.watch(shiftMovementsProvider(shiftId));

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: Text('Detail Shift #$shiftId'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: () {
              ref.invalidate(shiftDetailProvider(shiftId));
              ref.invalidate(shiftMovementsProvider(shiftId));
            },
          ),
        ],
      ),
      body: shiftAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat rincian shift...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat detail shift.',
          onRetry: () => ref.invalidate(shiftDetailProvider(shiftId)),
        ),
        data: (shift) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              // Kartu Status & Info Dasar
              KCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Informasi Sesi Shift',
                          style: AppTextStyles.sectionTitle,
                        ),
                        _buildStatusBadge(shift.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    _buildRow('ID Kasir', 'Kasir #${shift.userId}'),
                    const SizedBox(height: AppSpacing.xs),
                    _buildRow(
                      'Waktu Buka',
                      shift.openedAt != null
                          ? formatDateTime(shift.openedAt!)
                          : '-',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _buildRow(
                      'Waktu Tutup',
                      shift.closedAt != null
                          ? formatDateTime(shift.closedAt!)
                          : '(Masih aktif)',
                    ),
                    if (shift.closedBy != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _buildRow('Ditutup Oleh', 'User #${shift.closedBy}'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Kartu Keuangan Kas
              KCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rekonsiliasi Kas',
                      style: AppTextStyles.sectionTitle,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    _buildRow(
                      'Modal Kas Awal',
                      formatRupiah(shift.openingCash),
                    ),
                    if (shift.expectedCash != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _buildRow(
                        'Saldo Diharapkan (Sistem)',
                        formatRupiah(shift.expectedCash!),
                      ),
                    ],
                    if (shift.countedCash != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _buildRow(
                        'Uang Fisik Dihitung',
                        formatRupiah(shift.countedCash!),
                      ),
                    ],
                    if (shift.difference != null) ...[
                      const Divider(height: AppSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Selisih Kas',
                            style: AppTextStyles.bodyBold,
                          ),
                          Row(
                            children: [
                              MoneyText(
                                amount: shift.difference!,
                                style: AppTextStyles.bodyBold.copyWith(
                                  color: shift.difference == 0
                                      ? AppColors.success
                                      : (shift.difference! > 0
                                            ? AppColors.secondary
                                            : AppColors.danger),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              if (shift.difference == 0)
                                KBadge.success('Pas')
                              else if (shift.difference! > 0)
                                KBadge(
                                  text: 'Lebih',
                                  variant: KBadgeVariant.secondary,
                                )
                              else
                                KBadge.danger('Kurang'),
                            ],
                          ),
                        ],
                      ),
                    ],
                    if (shift.closeNote != null &&
                        shift.closeNote!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        'Catatan Penutupan:',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 2),
                      Text(shift.closeNote!, style: AppTextStyles.body),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Tombol Tutup Paksa jika status masih 'open'
              if (shift.isOpen) ...[
                KButton(
                  text: 'Tutup Paksa Shift Ini',
                  variant: KButtonVariant.danger,
                  icon: Icons.lock_clock_outlined,
                  onPressed: () => _handleForceClose(context, ref),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],

              // Seksi Daftar Mutasi Kas
              const Text(
                'Daftar Mutasi Kas Shift Ini',
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: AppSpacing.sm),

              movementsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => StateView.error(
                  message: err is ApiException
                      ? err.message
                      : 'Gagal memuat mutasi kas.',
                  onRetry: () =>
                      ref.invalidate(shiftMovementsProvider(shiftId)),
                ),
                data: (movements) {
                  if (movements.isEmpty) {
                    return StateView.empty(
                      message: 'Tidak ada catatan mutasi kas pada shift ini.',
                      icon: Icons.receipt_long_outlined,
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: movements.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final m = movements[index];
                      return KCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: m.isIn || m.isSale
                                  ? AppColors.secondaryTint
                                  : AppColors.dangerTint,
                              child: Icon(
                                m.isIn || m.isSale
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                size: 16,
                                color: m.isIn || m.isSale
                                    ? AppColors.secondary
                                    : AppColors.danger,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.typeLabel,
                                    style: AppTextStyles.bodyBold,
                                  ),
                                  if (m.reason != null && m.reason!.isNotEmpty)
                                    Text(
                                      m.reason!,
                                      style: AppTextStyles.caption,
                                    ),
                                  if (m.createdAt != null)
                                    Text(
                                      formatDateTime(m.createdAt!),
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              formatRupiah(m.amount),
                              style: AppTextStyles.bodyBold.copyWith(
                                color: m.isIn || m.isSale
                                    ? AppColors.secondary
                                    : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    switch (status) {
      case 'open':
        return KBadge.success('Aktif');
      case 'closed':
        return KBadge(text: 'Ditutup', variant: KBadgeVariant.neutral);
      case 'force_closed':
        return KBadge.danger('Ditutup Paksa');
      default:
        return KBadge(text: status, variant: KBadgeVariant.neutral);
    }
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.caption),
        Text(value, style: AppTextStyles.bodyBold),
      ],
    );
  }
}
