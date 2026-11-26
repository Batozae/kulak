import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/approval_controller.dart';
import '../widgets/approval_detail_sheet.dart';

/// Halaman daftar persetujuan void & refund untuk Pemilik.
class ApprovalListPage extends ConsumerWidget {
  const ApprovalListPage({super.key});

  static const _statusOptions = [
    (label: 'Menunggu', value: 'pending'),
    (label: 'Disetujui', value: 'approved'),
    (label: 'Ditolak', value: 'rejected'),
    (label: 'Semua', value: null),
  ];

  KBadge _statusBadge(String status) {
    switch (status) {
      case 'approved':
        return KBadge.success('Disetujui');
      case 'rejected':
        return KBadge.danger('Ditolak');
      case 'pending':
      default:
        return const KBadge(text: 'Menunggu', variant: KBadgeVariant.secondary);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approvalsAsync = ref.watch(approvalListControllerProvider);
    final selectedStatus = approvalsAsync.value?.statusFilter;

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(title: const Text('Persetujuan Void & Refund')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: _statusOptions.map((opt) {
                final isSelected = selectedStatus == opt.value;
                return ChoiceChip(
                  label: Text(opt.label),
                  selected: isSelected,
                  selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: isSelected ? AppColors.secondary : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.captionBold.copyWith(
                    color: isSelected ? AppColors.secondary : AppColors.text,
                  ),
                  onSelected: (_) => ref
                      .read(approvalListControllerProvider.notifier)
                      .filterStatus(opt.value),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: approvalsAsync.when(
              loading: () =>
                  const StateView.loading(message: 'Memuat pengajuan...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat daftar persetujuan.',
                onRetry: () =>
                    ref.read(approvalListControllerProvider.notifier).refresh(),
              ),
              data: (data) {
                if (data.approvals.isEmpty) {
                  return StateView.empty(
                    icon: Icons.fact_check_outlined,
                    message: 'Tidak ada pengajuan persetujuan.',
                    action: KButton(
                      text: 'Muat Ulang',
                      variant: KButtonVariant.secondary,
                      fullWidth: false,
                      onPressed: () => ref
                          .read(approvalListControllerProvider.notifier)
                          .refresh(),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(approvalListControllerProvider.notifier)
                      .refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: data.approvals.length + (data.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      if (index >= data.approvals.length) {
                        return Center(
                          child: KButton(
                            text: 'Muat Lagi',
                            variant: KButtonVariant.secondary,
                            fullWidth: false,
                            isLoading: data.isLoadingMore,
                            onPressed: () => ref
                                .read(approvalListControllerProvider.notifier)
                                .loadMore(),
                          ),
                        );
                      }

                      final ap = data.approvals[index];
                      return KCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        onTap: () async {
                          final msg = await ApprovalDetailSheet.show(
                            context,
                            approval: ap,
                          );
                          if (msg != null && context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    ap.invoiceNo ?? 'Transaksi #${ap.saleId}',
                                    style: AppTextStyles.bodyBold,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                _statusBadge(ap.status),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Kasir: ${ap.requestedByName ?? '-'} | ${ap.isVoid ? 'Void' : 'Refund'}',
                              style: AppTextStyles.caption,
                            ),
                            if (ap.reason != null && ap.reason!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                ap.reason!,
                                style: AppTextStyles.caption,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (ap.refundAmount > 0) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Refund (${ap.refundMethod == 'qris' ? 'QRIS' : 'Tunai'})',
                                    style: AppTextStyles.captionBold,
                                  ),
                                  MoneyText(
                                    amount: ap.refundAmount,
                                    style: AppTextStyles.bodyBold.copyWith(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
