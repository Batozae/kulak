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
import '../../domain/entities/purchase_invoice.dart';
import '../controllers/purchase_invoice_controller.dart';
import 'purchase_invoice_form_page.dart';

/// Halaman detail faktur pembelian.
/// Draft memiliki aksi Ubah, Hapus, dan Terima Barang; Received hanya baca.
class PurchaseInvoiceDetailPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceDetailPage({super.key, required this.invoiceId});

  final int invoiceId;

  @override
  ConsumerState<PurchaseInvoiceDetailPage> createState() =>
      _PurchaseInvoiceDetailPageState();
}

class _PurchaseInvoiceDetailPageState
    extends ConsumerState<PurchaseInvoiceDetailPage> {
  bool _isActionLoading = false;

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _editDraft(PurchaseInvoice invoice) async {
    final updated = await Navigator.of(context).push<PurchaseInvoice>(
      MaterialPageRoute(
        builder: (_) => PurchaseInvoiceFormPage(existingInvoice: invoice),
      ),
    );
    if (updated != null && mounted) {
      ref.invalidate(purchaseInvoiceDetailProvider(widget.invoiceId));
      _showSnackBar('Draf faktur diperbarui.');
    }
  }

  Future<void> _deleteDraft(PurchaseInvoice invoice) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Draf Faktur?',
      message:
          'Draf faktur ${invoice.referenceNo ?? '#${invoice.id}'} akan dihapus permanen.',
      confirmLabel: 'Hapus',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isActionLoading = true);
    try {
      await ref
          .read(purchaseInvoiceListControllerProvider.notifier)
          .deleteInvoice(invoice.id);
      if (!mounted) return;
      _showSnackBar('Draf faktur berhasil dihapus.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _isActionLoading = false);
      _showSnackBar(e.message, isError: true);
    } catch (_) {
      setState(() => _isActionLoading = false);
      _showSnackBar('Gagal menghapus draf faktur.', isError: true);
    }
  }

  Future<void> _receiveInvoice(PurchaseInvoice invoice) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Terima Barang?',
      message: 'Stok produk dan harga modal rata-rata akan diperbarui. Faktur yang sudah diterima tidak dapat diubah atau dibatalkan.',
      confirmLabel: 'Terima Barang',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isActionLoading = true);
    try {
      await ref
          .read(purchaseInvoiceListControllerProvider.notifier)
          .receiveInvoice(invoice.id);
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      ref.invalidate(purchaseInvoiceDetailProvider(widget.invoiceId));
      _showSnackBar(
        'Barang berhasil diterima. Stok dan modal telah diperbarui.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnackBar(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionLoading = false);
      _showSnackBar('Gagal menerima barang.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      purchaseInvoiceDetailProvider(widget.invoiceId),
    );

    return AppScaffold(
      appBar: AppBar(title: const Text('Detail Faktur Pembelian')),
      body: detailAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat detail faktur...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat detail faktur.',
          onRetry: () =>
              ref.invalidate(purchaseInvoiceDetailProvider(widget.invoiceId)),
        ),
        data: (invoice) {
          final parsedDate = DateTime.tryParse(invoice.invoiceDate);

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                  child: Text(
                                    invoice.referenceNo?.isNotEmpty == true
                                        ? invoice.referenceNo!
                                        : 'Faktur #${invoice.id}',
                                    style: AppTextStyles.sectionTitle,
                                  ),
                                ),
                                invoice.isReceived
                                    ? KBadge.success('Diterima')
                                    : const KBadge(
                                        text: 'Draft',
                                        variant: KBadgeVariant.secondary,
                                      ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _InfoRow(
                              label: 'Supplier',
                              value: invoice.supplier?.name ?? '-',
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            _InfoRow(
                              label: 'Tanggal Faktur',
                              value: parsedDate != null
                                  ? formatDate(parsedDate)
                                  : invoice.invoiceDate,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            _InfoRow(
                              label: 'Sumber',
                              value: invoice.source == 'auto'
                                  ? 'Otomatis'
                                  : 'Manual',
                            ),
                            if (invoice.receivedAt != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              _InfoRow(
                                label: 'Diterima Pada',
                                value: formatDateTime(
                                  invoice.receivedAt!.toLocal(),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),
                      const Text(
                        'Item Pembelian',
                        style: AppTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      KCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          children: [
                            for (var i = 0; i < invoice.items.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: AppSpacing.md,
                                  color: AppColors.outline,
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          invoice.items[i].productName,
                                          style: AppTextStyles.bodyBold,
                                        ),
                                        Text(
                                          '${invoice.items[i].qty} ${invoice.items[i].unit} x ${formatRupiah(invoice.items[i].unitCost)}',
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  MoneyText(amount: invoice.items[i].subtotal),
                                ],
                              ),
                            ],
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              child: Divider(
                                height: 1,
                                color: AppColors.outline,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Faktur',
                                  style: AppTextStyles.sectionTitle,
                                ),
                                MoneyText(
                                  amount: invoice.total,
                                  style: AppTextStyles.totalAmount,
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

              if (invoice.isDraft)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.outline)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: KButton(
                              text: 'Hapus',
                              icon: Icons.delete_outline,
                              variant: KButtonVariant.danger,
                              fullWidth: false,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _deleteDraft(invoice),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: KButton(
                              text: 'Ubah Draf',
                              icon: Icons.edit_outlined,
                              variant: KButtonVariant.secondary,
                              fullWidth: false,
                              onPressed: _isActionLoading
                                  ? null
                                  : () => _editDraft(invoice),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      KButton(
                        text: 'Terima Barang',
                        icon: Icons.check_circle_outline,
                        variant: KButtonVariant.primary,
                        isLoading: _isActionLoading,
                        onPressed: () => _receiveInvoice(invoice),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            style: AppTextStyles.bodyBold,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
