import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/approval_request.dart';
import '../controllers/approval_controller.dart';

/// Bottom sheet detail & keputusan persetujuan void/refund untuk Pemilik.
class ApprovalDetailSheet extends ConsumerStatefulWidget {
  const ApprovalDetailSheet({
    super.key,
    required this.approval,
  });

  final ApprovalRequest approval;

  static Future<String?> show(
    BuildContext context, {
    required ApprovalRequest approval,
  }) {
    return KBottomSheet.show<String>(
      context: context,
      title: 'Detail Persetujuan',
      blur: false,
      child: ApprovalDetailSheet(approval: approval),
    );
  }

  @override
  ConsumerState<ApprovalDetailSheet> createState() =>
      _ApprovalDetailSheetState();
}

class _ApprovalDetailSheetState extends ConsumerState<ApprovalDetailSheet> {
  final _noteController = TextEditingController();
  bool _isSubmitting = false;
  String? _noteError;
  String? _generalError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  KBadge _statusBadge(String status) {
    switch (status) {
      case 'approved':
        return KBadge.success('Disetujui');
      case 'rejected':
        return KBadge.danger('Ditolak');
      case 'pending':
      default:
        return const KBadge(
          text: 'Menunggu',
          variant: KBadgeVariant.secondary,
        );
    }
  }

  Future<void> _handleApprove() async {
    if (_isSubmitting) return;

    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Setujui Pengajuan?',
      message:
          'Pengajuan ${widget.approval.isVoid ? 'Void' : 'Refund'} untuk ${widget.approval.invoiceNo ?? '#${widget.approval.saleId}'} akan disetujui. Stok dan kas akan disesuaikan.',
      confirmLabel: 'Setujui',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _noteError = null;
      _generalError = null;
    });

    try {
      await ref
          .read(approvalListControllerProvider.notifier)
          .approve(widget.approval.id, note: _noteController.text);
      if (!mounted) return;
      Navigator.of(context).pop('Pengajuan berhasil disetujui.');
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _noteError = e.firstErrorFor('note');
        _generalError ??= _noteError == null ? e.message : null;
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
        _generalError = 'Gagal menyetujui pengajuan.';
      });
    }
  }

  Future<void> _handleReject() async {
    if (_isSubmitting) return;

    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(() => _noteError = 'Catatan penolakan wajib diisi.');
      return;
    }

    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Tolak Pengajuan?',
      message:
          'Pengajuan ${widget.approval.isVoid ? 'Void' : 'Refund'} ini akan ditolak.',
      confirmLabel: 'Tolak',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _noteError = null;
      _generalError = null;
    });

    try {
      await ref
          .read(approvalListControllerProvider.notifier)
          .reject(widget.approval.id, note: note);
      if (!mounted) return;
      Navigator.of(context).pop('Pengajuan telah ditolak.');
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _noteError = e.firstErrorFor('note');
        _generalError ??= _noteError == null ? e.message : null;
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
        _generalError = 'Gagal menolak pengajuan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ap = widget.approval;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ap.invoiceNo ?? 'Transaksi #${ap.saleId}',
                        style: AppTextStyles.sectionTitle,
                      ),
                      Text(
                        'Kasir: ${ap.requestedByName ?? '-'}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                _statusBadge(ap.status),
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Jenis', style: AppTextStyles.caption),
                      Text(
                        ap.isVoid ? 'Void Penuh' : 'Refund Item',
                        style: AppTextStyles.bodyBold,
                      ),
                    ],
                  ),
                  if (ap.refundAmount > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Nominal Refund',
                          style: AppTextStyles.caption,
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
                  if (ap.refundMethod != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Metode Refund',
                          style: AppTextStyles.caption,
                        ),
                        Text(
                          ap.refundMethod == 'qris' ? 'QRIS' : 'Tunai',
                          style: AppTextStyles.bodyBold,
                        ),
                      ],
                    ),
                  ],
                  if (ap.reason != null && ap.reason!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Text('Alasan', style: AppTextStyles.caption),
                    Text(ap.reason!, style: AppTextStyles.body),
                  ],
                ],
              ),
            ),

            if (ap.items.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              const Text('Item Retur', style: AppTextStyles.bodyBold),
              const SizedBox(height: AppSpacing.xs),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    for (var i = 0; i < ap.items.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: AppSpacing.sm,
                          color: AppColors.outline,
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${ap.items[i].name} (x${ap.items[i].qty})',
                              style: AppTextStyles.body,
                            ),
                          ),
                          MoneyText(amount: ap.items[i].amount),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],

            if (!ap.isPending) ...[
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Diputuskan oleh: ${ap.decidedByName ?? '-'}',
                      style: AppTextStyles.captionBold,
                    ),
                    if (ap.decidedAt != null)
                      Text(
                        formatDateTime(ap.decidedAt!.toLocal()),
                        style: AppTextStyles.caption,
                      ),
                    if (ap.note != null && ap.note!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text('Catatan: ${ap.note}', style: AppTextStyles.body),
                    ],
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.md),
              if (_generalError != null) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    _generalError!,
                    style: AppTextStyles.body.copyWith(color: AppColors.danger),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              KTextField(
                controller: _noteController,
                label: 'Catatan Keputusan (Wajib bila menolak)',
                hint: 'Tulis catatan untuk kasir...',
                maxLines: 2,
                errorText: _noteError,
                onChanged: (_) => setState(() => _noteError = null),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: KButton(
                      text: 'Tolak',
                      icon: Icons.close,
                      variant: KButtonVariant.danger,
                      fullWidth: false,
                      isLoading: _isSubmitting,
                      onPressed: _handleReject,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: KButton(
                      text: 'Setujui',
                      icon: Icons.check,
                      variant: KButtonVariant.primary,
                      fullWidth: false,
                      isLoading: _isSubmitting,
                      onPressed: _handleApprove,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
