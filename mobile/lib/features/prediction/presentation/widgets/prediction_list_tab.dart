import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../catalog/presentation/controllers/supplier_controller.dart';
import '../controllers/prediction_controller.dart';

/// Widget daftar prediksi bersama untuk sub-tab "Perlu Belanja" dan "Semua".
class PredictionListTab extends ConsumerWidget {
  const PredictionListTab({super.key, required this.needsRestockOnly});

  final bool needsRestockOnly;

  AsyncNotifierProvider<PredictionListController, PredictionListState>
  get _provider => needsRestockOnly
      ? restockPredictionListControllerProvider
      : allPredictionListControllerProvider;

  String _confidenceLabel(String c) {
    switch (c) {
      case 'high':
        return 'Tinggi';
      case 'medium':
        return 'Sedang';
      case 'low':
      default:
        return 'Rendah';
    }
  }

  String _formatDaysLeft(double? daysLeft) {
    if (daysLeft == null) return '-';
    return '${daysLeft.toStringAsFixed(1)} hr';
  }

  Future<void> _createDrafts(
    BuildContext context,
    WidgetRef ref,
    Set<int> selectedIds,
    int? supplierFilter,
  ) async {
    final isAll = selectedIds.isEmpty;
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Buat Draf Faktur Pembelian?',
      message: isAll
          ? 'Buat draf faktur otomatis untuk semua produk yang perlu belanja?'
          : 'Buat draf faktur otomatis untuk ${selectedIds.length} produk terpilih?',
      confirmLabel: 'Buat Draf',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final result = await ref
          .read(predictionActionControllerProvider.notifier)
          .createDrafts(
            supplierId: supplierFilter,
            productIds: isAll ? null : selectedIds.toList(),
          );
      if (!context.mounted) return;

      final skipped =
          result.skippedNoSupplierCount + result.skippedAlreadyDraftedCount;
      final summary =
          '${result.invoicesCreatedCount} draf faktur dibuat'
          '${skipped > 0 ? ', $skipped produk dilewati' : ''}.';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(summary)));
      context.go('/inventory?tab=3');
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
            content: Text('Gagal membuat draf faktur.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(_provider);
    final suppliers = ref.watch(suppliersProvider);
    final selectedIds = needsRestockOnly
        ? ref.watch(predictionSelectionProvider)
        : const <int>{};
    final isCreatingDraft = ref.watch(
      predictionActionControllerProvider.select((s) => s.isLoading),
    );
    final current = asyncState.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bar Filter Supplier & ABC
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.outline)),
          ),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int?>(
                  initialValue: current?.supplierId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Semua Supplier',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    filled: true,
                    fillColor: AppColors.field,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusButton,
                      ),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua Supplier'),
                    ),
                    ...suppliers.map(
                      (s) => DropdownMenuItem<int?>(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (val) => ref
                      .read(_provider.notifier)
                      .setFilters(supplierId: val, clearSupplier: val == null),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final abcOpt in [null, 'A', 'B', 'C']) ...[
                      ChoiceChip(
                        label: Text(
                          abcOpt == null ? 'Semua Kelas' : 'Kelas $abcOpt',
                        ),
                        selected: current?.abc == abcOpt,
                        selectedColor: AppColors.secondary.withValues(
                          alpha: 0.14,
                        ),
                        backgroundColor: AppColors.background,
                        side: BorderSide(
                          color: current?.abc == abcOpt
                              ? AppColors.secondary
                              : AppColors.outline,
                        ),
                        labelStyle: AppTextStyles.captionBold.copyWith(
                          color: current?.abc == abcOpt
                              ? AppColors.secondary
                              : AppColors.text,
                        ),
                        onSelected: (_) => ref
                            .read(_provider.notifier)
                            .setFilters(abc: abcOpt, clearAbc: abcOpt == null),
                      ),
                      if (abcOpt != 'C') const SizedBox(width: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: asyncState.when(
            loading: () =>
                const StateView.loading(message: 'Memuat prediksi stok...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat data prediksi.',
              onRetry: () => ref.read(_provider.notifier).refresh(),
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return StateView.empty(
                  icon: Icons.trending_up_outlined,
                  message: needsRestockOnly
                      ? 'Tidak ada produk yang perlu belanja saat ini.'
                      : 'Belum ada data prediksi tersedia.',
                  action: KButton(
                    text: 'Muat Ulang',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () => ref.read(_provider.notifier).refresh(),
                  ),
                );
              }

              final isWide =
                  MediaQuery.of(context).size.width >
                  AppSpacing.dualPanelBreakpoint;

              return RefreshIndicator(
                onRefresh: () => ref.read(_provider.notifier).refresh(),
                child: isWide
                    ? _buildTable(context, ref, data, selectedIds)
                    : _buildCards(context, ref, data, selectedIds),
              );
            },
          ),
        ),

        if (needsRestockOnly && (current?.items.isNotEmpty ?? false))
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.outline)),
            ),
            child: KButton(
              text: selectedIds.isEmpty
                  ? 'Buat draf faktur (Semua)'
                  : 'Buat draf faktur (${selectedIds.length})',
              icon: Icons.description_outlined,
              variant: KButtonVariant.primary,
              isLoading: isCreatingDraft,
              onPressed: () =>
                  _createDrafts(context, ref, selectedIds, current?.supplierId),
            ),
          ),
      ],
    );
  }

  Widget _buildCards(
    BuildContext context,
    WidgetRef ref,
    PredictionListState data,
    Set<int> selectedIds,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: data.items.length + (data.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index >= data.items.length) {
          return Center(
            child: KButton(
              text: 'Muat Lagi',
              variant: KButtonVariant.secondary,
              fullWidth: false,
              isLoading: data.isLoadingMore,
              onPressed: () => ref.read(_provider.notifier).loadMore(),
            ),
          );
        }

        final item = data.items[index];
        final productId = item.product?.id;
        final isSelected = productId != null && selectedIds.contains(productId);

        return KCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          onTap: productId != null
              ? () => context.push('/prediction/$productId')
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (needsRestockOnly && productId != null)
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => ref
                          .read(predictionSelectionProvider.notifier)
                          .toggle(productId),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.product?.name ?? '-',
                          style: AppTextStyles.bodyBold,
                        ),
                        Text(
                          item.supplier?.name ?? 'Tanpa Supplier',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  KBadge(
                    text: 'Kelas ${item.abc}',
                    variant: KBadgeVariant.secondary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (item.needsRestock ||
                      (item.product != null &&
                          item.product!.stockQty <= item.reorderPoint))
                    KBadge.danger(
                      'Perlu belanja',
                      icon: Icons.warning_amber_outlined,
                    ),
                  if (item.fallbackUsed)
                    const KBadge(
                      text: 'Aturan sederhana',
                      variant: KBadgeVariant.neutral,
                    ),
                  KBadge(
                    text: 'Keyakinan: ${_confidenceLabel(item.confidence)}',
                    variant: KBadgeVariant.neutral,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Stok: ${item.product?.stockQty ?? 0} ${item.product?.unit ?? ''} | ROP: ${item.reorderPoint} | Sisa: ${_formatDaysLeft(item.daysLeft)}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saran: ${item.suggestedQty} ${item.product?.unit ?? ''}',
                    style: AppTextStyles.bodyBold,
                  ),
                  MoneyText(
                    amount: item.estCost,
                    style: AppTextStyles.bodyBold,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTable(
    BuildContext context,
    WidgetRef ref,
    PredictionListState data,
    Set<int> selectedIds,
  ) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        KCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                if (needsRestockOnly) const DataColumn(label: Text('Pilih')),
                const DataColumn(label: Text('Produk')),
                const DataColumn(label: Text('Stok')),
                const DataColumn(label: Text('Sisa Hari')),
                const DataColumn(label: Text('ROP')),
                const DataColumn(label: Text('Saran Qty')),
                const DataColumn(label: Text('Est. Biaya')),
                const DataColumn(label: Text('Keyakinan')),
                const DataColumn(label: Text('ABC')),
                const DataColumn(label: Text('Status')),
              ],
              rows: data.items.map((item) {
                final productId = item.product?.id;
                final isSelected =
                    productId != null && selectedIds.contains(productId);
                return DataRow(
                  onSelectChanged: productId != null
                      ? (_) => context.push('/prediction/$productId')
                      : null,
                  cells: [
                    if (needsRestockOnly)
                      DataCell(
                        Checkbox(
                          value: isSelected,
                          onChanged: productId != null
                              ? (_) => ref
                                    .read(predictionSelectionProvider.notifier)
                                    .toggle(productId)
                              : null,
                        ),
                      ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.product?.name ?? '-',
                            style: AppTextStyles.bodyBold,
                          ),
                          if (item.supplier != null)
                            Text(
                              item.supplier!.name,
                              style: AppTextStyles.caption,
                            ),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(
                        '${item.product?.stockQty ?? 0} ${item.product?.unit ?? ''}',
                      ),
                    ),
                    DataCell(Text(_formatDaysLeft(item.daysLeft))),
                    DataCell(Text('${item.reorderPoint}')),
                    DataCell(
                      Text(
                        '${item.suggestedQty} ${item.product?.unit ?? ''}',
                        style: AppTextStyles.bodyBold,
                      ),
                    ),
                    DataCell(MoneyText(amount: item.estCost)),
                    DataCell(Text(_confidenceLabel(item.confidence))),
                    DataCell(
                      KBadge(text: item.abc, variant: KBadgeVariant.secondary),
                    ),
                    DataCell(
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          if (item.needsRestock ||
                              (item.product != null &&
                                  item.product!.stockQty <= item.reorderPoint))
                            KBadge.danger(
                              'Perlu belanja',
                              icon: Icons.warning_amber_outlined,
                            ),
                          if (item.fallbackUsed)
                            const KBadge(
                              text: 'Aturan sederhana',
                              variant: KBadgeVariant.neutral,
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        if (data.hasMore) ...[
          const SizedBox(height: AppSpacing.md),
          Center(
            child: KButton(
              text: 'Muat Lagi',
              variant: KButtonVariant.secondary,
              fullWidth: false,
              isLoading: data.isLoadingMore,
              onPressed: () => ref.read(_provider.notifier).loadMore(),
            ),
          ),
        ],
      ],
    );
  }
}
