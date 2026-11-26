import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../approval/presentation/widgets/return_request_sheet.dart';
import '../../domain/entities/sale.dart';
import '../controllers/checkout_controller.dart';

/// Bottom sheet detail transaksi untuk Kasir dan Pemilik.
/// Kasir tidak pernah melihat field modal ([Sale.costTotal]).
class SaleDetailSheet extends ConsumerWidget {
  const SaleDetailSheet({super.key, required this.sale});

  final Sale sale;

  static Future<void> show(BuildContext context, {required Sale sale}) {
    return KBottomSheet.show<void>(
      context: context,
      title: 'Detail Transaksi',
      blur: false,
      child: SaleDetailSheet(sale: sale),
    );
  }

  KBadge _statusBadge(String status) {
    switch (status) {
      case 'completed':
        return KBadge.success('Selesai');
      case 'pending':
        return const KBadge(text: 'Tertunda', variant: KBadgeVariant.secondary);
      case 'voided':
        return KBadge.danger('Void');
      case 'cancelled':
        return const KBadge(text: 'Dibatalkan', variant: KBadgeVariant.neutral);
      default:
        return KBadge(text: status);
    }
  }

  String _returnStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu Persetujuan';
      case 'approved':
        return 'Disetujui';
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = ref.watch(sessionProvider)?.isOwner == true;
    final isDownloading = ref.watch(
      checkoutControllerProvider.select((s) => s.isDownloadingReceipt),
    );
    final timestamp = sale.completedAt ?? sale.createdAt;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Invoice + Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sale.invoiceNo ?? 'Tertunda #${sale.id}',
                        style: AppTextStyles.sectionTitle,
                      ),
                      if (timestamp != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          formatDateTime(timestamp.toLocal()),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                _statusBadge(sale.status),
              ],
            ),

            if (sale.customer != null) ...[
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '${sale.customer!.name} (${sale.customer!.phone})',
                        style: AppTextStyles.body,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.md),
            const Text('Daftar Item', style: AppTextStyles.bodyBold),
            const SizedBox(height: AppSpacing.xs),

            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  for (var i = 0; i < sale.items.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: AppSpacing.md,
                        color: AppColors.outline,
                      ),
                    _SaleItemRow(item: sale.items[i]),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Ringkasan Pembayaran
            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Subtotal',
                    child: MoneyText(amount: sale.subtotal),
                  ),
                  if (sale.discountTotal > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    _SummaryRow(
                      label: 'Diskon',
                      child: MoneyText(
                        amount: -sale.discountTotal,
                        style: AppTextStyles.bodyBold.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Divider(height: 1, color: AppColors.outline),
                  ),
                  _SummaryRow(
                    label: 'Total',
                    child: MoneyText(
                      amount: sale.total,
                      style: AppTextStyles.sectionTitle,
                    ),
                  ),
                  if (sale.payments.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    for (final p in sale.payments)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: _SummaryRow(
                          label:
                              'Bayar (${p.method == 'qris' ? 'QRIS' : 'Tunai'}${p.reference != null ? ' │ ${p.reference}' : ''})',
                          child: MoneyText(amount: p.amount),
                        ),
                      ),
                    if (sale.changeAmount > 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _SummaryRow(
                        label: 'Kembalian',
                        child: MoneyText(
                          amount: sale.changeAmount,
                          style: AppTextStyles.bodyBold.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                  if (isOwner && sale.costTotal != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Divider(height: 1, color: AppColors.outline),
                    ),
                    _SummaryRow(
                      label: 'Total Modal (HPP)',
                      child: MoneyText(
                        amount: sale.costTotal!,
                        style: AppTextStyles.bodyBold.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Status return_request (baca saja)
            if (sale.returnRequest != null) ...[
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pengajuan ${sale.returnRequest!.type == 'void' ? 'Void' : 'Refund'}',
                          style: AppTextStyles.bodyBold,
                        ),
                        KBadge(
                          text: _returnStatusLabel(sale.returnRequest!.status),
                          variant: sale.returnRequest!.status == 'approved'
                              ? KBadgeVariant.success
                              : sale.returnRequest!.status == 'rejected'
                              ? KBadgeVariant.danger
                              : KBadgeVariant.secondary,
                        ),
                      ],
                    ),
                    if (sale.returnRequest!.reason != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Alasan: ${sale.returnRequest!.reason}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                    if (sale.returnRequest!.note != null &&
                        sale.returnRequest!.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Catatan: ${sale.returnRequest!.note}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],

            // Daftar returns (baca saja)
            if (sale.returns.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              const Text('Riwayat Retur / Void', style: AppTextStyles.bodyBold),
              const SizedBox(height: AppSpacing.xs),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    for (var i = 0; i < sale.returns.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: AppSpacing.sm,
                          color: AppColors.outline,
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${sale.returns[i].type == 'void' ? 'Void' : 'Refund'} (${sale.returns[i].refundMethod == 'qris' ? 'QRIS' : 'Tunai'})',
                            style: AppTextStyles.body,
                          ),
                          MoneyText(
                            amount: sale.returns[i].refundAmount,
                            style: AppTextStyles.bodyBold.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],

            if (sale.status == 'completed') ...[
              const SizedBox(height: AppSpacing.lg),
              KButton(
                text: 'Struk PDF',
                icon: Icons.receipt_long_outlined,
                variant: KButtonVariant.secondary,
                isLoading: isDownloading,
                onPressed: () async {
                  final err = await ref
                      .read(checkoutControllerProvider.notifier)
                      .openReceipt(sale.id, invoiceNo: sale.invoiceNo);
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(err),
                        backgroundColor: AppColors.danger,
                      ),
                    );
                  }
                },
              ),
              if (!isOwner && sale.returnRequest?.status != 'pending') ...[
                const SizedBox(height: AppSpacing.sm),
                KButton(
                  text: 'Ajukan Void / Refund',
                  icon: Icons.assignment_return_outlined,
                  variant: KButtonVariant.danger,
                  onPressed: () async {
                    final submitted = await ReturnRequestSheet.show(
                      context,
                      sale: sale,
                    );
                    if (submitted != null && context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Pengajuan void/refund berhasil dikirim.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SaleItemRow extends StatelessWidget {
  const _SaleItemRow({required this.item});

  final SaleItem item;

  @override
  Widget build(BuildContext context) {
    final lineTotal = (item.price * item.qty) - item.discount;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.nameSnapshot, style: AppTextStyles.bodyBold),
              Text(
                '${item.qty} x ${formatRupiah(item.price)}',
                style: AppTextStyles.caption,
              ),
              if (item.discount > 0)
                Text(
                  'Diskon: -${formatRupiah(item.discount)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
            ],
          ),
        ),
        MoneyText(amount: lineTotal),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: AppTextStyles.body)),
        const SizedBox(width: AppSpacing.sm),
        child,
      ],
    );
  }
}
