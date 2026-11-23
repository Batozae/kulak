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
import '../../domain/entities/shift_entity.dart';
import '../controllers/owner_shift_controller.dart';
import '../widgets/force_close_dialog.dart';
import 'owner_shift_detail_page.dart';

/// Halaman Daftar dan Pengawasan Shift untuk Pemilik Usaha (Dokumen 05 Bagian 4 & Dokumen 02 Bagian 4).
class OwnerShiftListPage extends ConsumerStatefulWidget {
  const OwnerShiftListPage({super.key});

  @override
  ConsumerState<OwnerShiftListPage> createState() => _OwnerShiftListPageState();
}

class _OwnerShiftListPageState extends ConsumerState<OwnerShiftListPage> {
  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2025),
      lastDate: now,
    );

    if (picked != null) {
      final formatted =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      if (isFrom) {
        ref
            .read(ownerShiftControllerProvider.notifier)
            .applyFilter(from: formatted);
      } else {
        ref
            .read(ownerShiftControllerProvider.notifier)
            .applyFilter(to: formatted);
      }
    }
  }

  Future<void> _handleForceClose(ShiftEntity shift) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Tutup Paksa Shift #${shift.id}',
      message:
          'Apakah Anda yakin ingin menutup paksa shift kasir #${shift.userId}? Anda akan diminta memasukkan alasan penutupan.',
      confirmLabel: 'Lanjutkan',
      isDestructive: true,
      icon: Icons.warning_amber_rounded,
    );

    if (confirmed != true || !mounted) return;

    final result = await ForceCloseDialog.show(
      context: context,
      shiftId: shift.id,
    );

    if (result == null || !mounted) return;

    try {
      await ref
          .read(ownerShiftControllerProvider.notifier)
          .forceCloseShift(
            shift.id,
            closeNote: result.closeNote,
            countedCash: result.countedCash,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shift #${shift.id} berhasil ditutup paksa.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    } catch (_) {
      if (mounted) {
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
  Widget build(BuildContext context) {
    final state = ref.watch(ownerShiftControllerProvider);
    final cashiersAsync = ref.watch(cashiersListProvider);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Pengawasan Shift'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: () =>
                ref.read(ownerShiftControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Filter Bar Kasir & Tanggal ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Dropdown Kasir
                  cashiersAsync.when(
                    data: (cashiers) {
                      final selectedUserId = state.value?.selectedUserId;
                      return Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusButton,
                          ),
                          border: Border.all(color: AppColors.outline),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: selectedUserId,
                            hint: const Text(
                              'Semua Kasir',
                              style: AppTextStyles.caption,
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text(
                                  'Semua Kasir',
                                  style: AppTextStyles.body,
                                ),
                              ),
                              ...cashiers.map(
                                (c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(
                                    c.name,
                                    style: AppTextStyles.body,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val == null) {
                                ref
                                    .read(ownerShiftControllerProvider.notifier)
                                    .applyFilter(clearUser: true);
                              } else {
                                ref
                                    .read(ownerShiftControllerProvider.notifier)
                                    .applyFilter(userId: val);
                              }
                            },
                          ),
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  const SizedBox(width: AppSpacing.sm),

                  // Filter Tanggal Dari
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      minimumSize: const Size(0, 38),
                    ),
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(
                      state.value?.fromDate ?? 'Dari Tgl',
                      style: AppTextStyles.caption,
                    ),
                    onPressed: () => _pickDate(isFrom: true),
                  ),
                  const SizedBox(width: AppSpacing.xs),

                  // Filter Tanggal Sampai
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      minimumSize: const Size(0, 38),
                    ),
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(
                      state.value?.toDate ?? 'Sampai Tgl',
                      style: AppTextStyles.caption,
                    ),
                    onPressed: () => _pickDate(isFrom: false),
                  ),

                  // Tombol Bersihkan Filter
                  if (state.value?.selectedUserId != null ||
                      state.value?.fromDate != null ||
                      state.value?.toDate != null ||
                      state.value?.selectedStatus != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: 'Reset Filter',
                      onPressed: () {
                        ref
                            .read(ownerShiftControllerProvider.notifier)
                            .applyFilter(
                              clearUser: true,
                              clearFrom: true,
                              clearTo: true,
                              clearStatus: true,
                            );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ─── Chips Filter Status (Semua / Aktif / Ditutup / Ditutup Paksa) ───
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildStatusChip(
                    'Semua Status',
                    null,
                    state.value?.selectedStatus,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _buildStatusChip(
                    'Aktif',
                    'open',
                    state.value?.selectedStatus,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _buildStatusChip(
                    'Ditutup',
                    'closed',
                    state.value?.selectedStatus,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _buildStatusChip(
                    'Ditutup Paksa',
                    'force_closed',
                    state.value?.selectedStatus,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // ─── Konten Daftar Shift ─────────────────────────────────────────────
          Expanded(
            child: state.when(
              loading: () =>
                  const StateView.loading(message: 'Memuat riwayat shift...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat daftar shift.',
                onRetry: () =>
                    ref.read(ownerShiftControllerProvider.notifier).refresh(),
              ),
              data: (data) {
                if (data.shifts.isEmpty) {
                  return StateView.empty(
                    message: 'Tidak ada sesi shift yang sesuai dengan filter.',
                    icon: Icons.schedule_outlined,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(ownerShiftControllerProvider.notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Text(
                          'Menampilkan ${data.shifts.length} dari ${data.total} sesi shift',
                          style: AppTextStyles.caption,
                        ),
                      ),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: data.shifts.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final shift = data.shifts[index];
                          return _buildShiftCard(shift);
                        },
                      ),
                      if (data.hasMore) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: data.isLoadingMore
                              ? const CircularProgressIndicator()
                              : KButton(
                                  text: 'Muat Lebih Banyak',
                                  variant: KButtonVariant.secondary,
                                  fullWidth: false,
                                  onPressed: () => ref
                                      .read(
                                        ownerShiftControllerProvider.notifier,
                                      )
                                      .loadMore(),
                                ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(
    String label,
    String? statusValue,
    String? currentStatus,
  ) {
    final isSelected = currentStatus == statusValue;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.secondary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.field : AppColors.text,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        if (statusValue == null) {
          ref
              .read(ownerShiftControllerProvider.notifier)
              .applyFilter(clearStatus: true);
        } else {
          ref
              .read(ownerShiftControllerProvider.notifier)
              .applyFilter(status: statusValue);
        }
      },
    );
  }

  Widget _buildShiftCard(ShiftEntity shift) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OwnerShiftDetailPage(shiftId: shift.id),
          ),
        );
      },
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
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text('Shift #${shift.id}', style: AppTextStyles.bodyBold),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Kasir #${shift.userId}', style: AppTextStyles.caption),
                ],
              ),
              _buildBadge(shift.status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Buka: ${shift.openedAt != null ? formatDateTime(shift.openedAt!) : "-"}',
                style: AppTextStyles.caption,
              ),
              Text(
                'Modal: ${formatRupiah(shift.openingCash)}',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (shift.closedAt != null) ...[
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tutup: ${formatDateTime(shift.closedAt!)}',
                  style: AppTextStyles.caption,
                ),
                if (shift.difference != null)
                  Row(
                    children: [
                      Text('Selisih: ', style: AppTextStyles.caption),
                      MoneyText(
                        amount: shift.difference!,
                        style: AppTextStyles.caption.copyWith(
                          color: shift.difference == 0
                              ? AppColors.success
                              : (shift.difference! > 0
                                    ? AppColors.secondary
                                    : AppColors.danger),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],

          if (shift.isOpen) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: KButton(
                text: 'Tutup Paksa',
                variant: KButtonVariant.danger,
                fullWidth: false,
                icon: Icons.lock_clock_outlined,
                onPressed: () => _handleForceClose(shift),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBadge(String status) {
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
}
