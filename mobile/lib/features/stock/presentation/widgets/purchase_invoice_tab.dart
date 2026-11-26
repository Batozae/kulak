import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../domain/entities/purchase_invoice.dart';
import '../controllers/purchase_invoice_controller.dart';
import '../pages/purchase_invoice_detail_page.dart';
import '../pages/purchase_invoice_form_page.dart';

/// Konten tab Faktur pada halaman Inventori Pemilik.
class PurchaseInvoiceTab extends ConsumerWidget {
  const PurchaseInvoiceTab({super.key});

  static const _statusOptions = [
    (label: 'Semua', value: null),
    (label: 'Draft', value: 'draft'),
    (label: 'Diterima', value: 'received'),
  ];

  Future<void> _openCreateForm(BuildContext context) async {
    await Navigator.of(context).push<PurchaseInvoice>(
      MaterialPageRoute(builder: (_) => const PurchaseInvoiceFormPage()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(purchaseInvoiceListControllerProvider);
    final selectedStatus = invoicesAsync.value?.statusFilter;

    return Column(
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
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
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
                      color: isSelected
                          ? AppColors.secondary
                          : AppColors.outline,
                    ),
                    labelStyle: AppTextStyles.captionBold.copyWith(
                      color: isSelected ? AppColors.secondary : AppColors.text,
                    ),
                    onSelected: (_) => ref
                        .read(purchaseInvoiceListControllerProvider.notifier)
                        .filterStatus(opt.value),
                  );
                }).toList(),
              ),
              KButton(
                text: 'Buat',
                icon: Icons.add,
                variant: KButtonVariant.primary,
                fullWidth: false,
                onPressed: () => _openCreateForm(context),
              ),
            ],
          ),
        ),

        Expanded(
          child: invoicesAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat faktur pembelian...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat daftar faktur.',
              onRetry: () => ref
                  .read(purchaseInvoiceListControllerProvider.notifier)
                  .refresh(),
            ),
            data: (data) {
              if (data.invoices.isEmpty) {
                return StateView.empty(
                  icon: Icons.description_outlined,
                  message: 'Belum ada faktur pembelian.',
                  action: KButton(
                    text: 'Buat Faktur',
                    icon: Icons.add,
                    variant: KButtonVariant.primary,
                    fullWidth: false,
                    onPressed: () => _openCreateForm(context),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => ref
                    .read(purchaseInvoiceListControllerProvider.notifier)
                    .refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: data.invoices.length + (data.hasMore ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index >= data.invoices.length) {
                      return Center(
                        child: KButton(
                          text: 'Muat Lagi',
                          variant: KButtonVariant.secondary,
                          fullWidth: false,
                          isLoading: data.isLoadingMore,
                          onPressed: () => ref
                              .read(
                                purchaseInvoiceListControllerProvider.notifier,
                              )
                              .loadMore(),
                        ),
                      );
                    }

                    final inv = data.invoices[index];
                    final parsedDate = DateTime.tryParse(inv.invoiceDate);
                    final dateText = parsedDate != null
                        ? formatDate(parsedDate)
                        : inv.invoiceDate;

                    return KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              PurchaseInvoiceDetailPage(invoiceId: inv.id),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  inv.referenceNo?.isNotEmpty == true
                                      ? inv.referenceNo!
                                      : 'Faktur #${inv.id}',
                                  style: AppTextStyles.bodyBold,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              inv.isReceived
                                  ? KBadge.success('Diterima')
                                  : const KBadge(
                                      text: 'Draft',
                                      variant: KBadgeVariant.secondary,
                                    ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${inv.supplier?.name ?? '-'} │ $dateText',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KBadge(
                                    text: inv.source == 'auto'
                                        ? 'Auto'
                                        : 'Manual',
                                    variant: KBadgeVariant.neutral,
                                  ),
                                  if (inv.itemsCount != null) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      '${inv.itemsCount} item',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ],
                              ),
                              MoneyText(
                                amount: inv.total,
                                style: AppTextStyles.sectionTitle,
                              ),
                            ],
                          ),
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
    );
  }
}
