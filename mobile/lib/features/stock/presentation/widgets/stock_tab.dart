import 'dart:async';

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
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../catalog/data/models/product_model.dart';
import '../../../catalog/presentation/controllers/product_search_provider.dart';
import '../../domain/entities/inventory_summary.dart';
import '../controllers/stock_controller.dart';
import '../pages/opname_detail_page.dart';
import '../pages/opname_form_page.dart';
import 'stock_adjustment_sheet.dart';

/// Konten tab Stok pada halaman Inventori Pemilik.
/// Memuat ringkasan inventaris, kurangi stok, riwayat pergerakan, dan opname.
class StockTab extends ConsumerStatefulWidget {
  const StockTab({super.key});

  @override
  ConsumerState<StockTab> createState() => _StockTabState();
}

class _StockTabState extends ConsumerState<StockTab> {
  int _sectionIndex = 0; // 0 = Pergerakan Stok, 1 = Opname

  Future<void> _openAdjustment() async {
    final ok = await StockAdjustmentSheet.show(context);
    if (ok == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Stok berhasil dikurangi.')));
    }
  }

  Future<void> _openCreateOpname() async {
    final created = await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const OpnameFormPage()));
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock opname berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // 1. Ringkasan Inventaris
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: _InventorySummaryCard(),
          ),
        ),

        // 2. Aksi Cepat & Pemilih Segmen (Pergerakan | Opname)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: KButton(
                        text: 'Kurangi Stok',
                        icon: Icons.remove_circle_outline,
                        variant: KButtonVariant.danger,
                        fullWidth: false,
                        onPressed: _openAdjustment,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: KButton(
                        text: 'Opname Baru',
                        icon: Icons.fact_check_outlined,
                        variant: KButtonVariant.primary,
                        fullWidth: false,
                        onPressed: _openCreateOpname,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: KButton(
                        text: 'Pergerakan Stok',
                        variant: _sectionIndex == 0
                            ? KButtonVariant.secondary
                            : KButtonVariant.text,
                        fullWidth: false,
                        onPressed: () => setState(() => _sectionIndex = 0),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: KButton(
                        text: 'Riwayat Opname',
                        variant: _sectionIndex == 1
                            ? KButtonVariant.secondary
                            : KButtonVariant.text,
                        fullWidth: false,
                        onPressed: () => setState(() => _sectionIndex = 1),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (_sectionIndex == 0)
          const _MovementsSliverSection()
        else
          const _OpnamesSliverSection(),
      ],
    );
  }
}

class _InventorySummaryCard extends ConsumerWidget {
  const _InventorySummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(inventorySummaryProvider);

    return summaryAsync.when(
      loading: () => const KCard(
        padding: EdgeInsets.all(AppSpacing.md),
        child: StateView.loading(message: 'Memuat ringkasan inventaris...'),
      ),
      error: (err, _) => KCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat ringkasan inventaris.',
          onRetry: () => ref.invalidate(inventorySummaryProvider),
        ),
      ),
      data: (summary) => _SummaryContent(summary: summary),
    );
  }
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});

  final InventorySummary summary;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Ringkasan Inventaris', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              _MetricChip(
                label: 'Produk Aktif',
                value: '${summary.productsCount}',
              ),
              _MetricChip(
                label: 'Nilai Stok',
                value: formatRupiah(summary.totalStockValue),
              ),
              _MetricChip(
                label: 'Stok Menipis',
                value: '${summary.lowStockCount}',
                valueColor: summary.lowStockCount > 0
                    ? AppColors.secondary
                    : null,
              ),
              _MetricChip(
                label: 'Stok Habis',
                value: '${summary.outOfStockCount}',
                valueColor: summary.outOfStockCount > 0
                    ? AppColors.danger
                    : null,
              ),
            ],
          ),
          if (summary.valueByCategory.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.outline),
            const SizedBox(height: AppSpacing.sm),
            const Text('Nilai per Kategori', style: AppTextStyles.captionBold),
            const SizedBox(height: AppSpacing.xs),
            for (final cat in summary.valueByCategory)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${cat.name} (${cat.productsCount})',
                        style: AppTextStyles.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    MoneyText(
                      amount: cat.stockValue,
                      style: AppTextStyles.captionBold,
                    ),
                  ],
                ),
              ),
          ],
          if (summary.lowStockProducts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.outline),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Perlu Perhatian (Stok <= Min)',
              style: AppTextStyles.captionBold,
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final p in summary.lowStockProducts.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: AppTextStyles.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${p.stockQty} / min ${p.minStock} ${p.unit}',
                      style: AppTextStyles.captionBold.copyWith(
                        color: p.stockQty <= 0
                            ? AppColors.danger
                            : AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppTextStyles.caption),
          Text(
            value,
            style: AppTextStyles.bodyBold.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _MovementsSliverSection extends ConsumerWidget {
  const _MovementsSliverSection();

  static const _types = [
    (label: 'Semua', value: null),
    (label: 'sale', value: 'sale'),
    (label: 'return', value: 'return'),
    (label: 'purchase', value: 'purchase'),
    (label: 'opname', value: 'opname'),
    (label: 'manual', value: 'manual'),
  ];

  Future<void> _pickProductFilter(BuildContext context, WidgetRef ref) async {
    final selected = await KBottomSheet.show<ProductModel>(
      context: context,
      title: 'Filter Produk',
      blur: false,
      child: const _MovementProductFilterPicker(),
    );
    if (selected != null) {
      ref
          .read(stockMovementsControllerProvider.notifier)
          .setFilters(productId: selected.id, productName: selected.name);
    }
  }

  KBadge _typeBadge(String type) {
    switch (type) {
      case 'purchase':
      case 'return':
        return KBadge.success(type);
      case 'sale':
        return KBadge(text: type, variant: KBadgeVariant.secondary);
      case 'manual':
        return KBadge.danger(type);
      case 'opname':
      default:
        return KBadge(text: type, variant: KBadgeVariant.neutral);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movementsAsync = ref.watch(stockMovementsControllerProvider);
    final current = movementsAsync.value;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Filter Produk & Tipe
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ActionChip(
                avatar: const Icon(Icons.filter_alt_outlined, size: 16),
                label: Text(
                  current?.productNameFilter ?? 'Semua Produk',
                  style: AppTextStyles.captionBold,
                ),
                onPressed: () => _pickProductFilter(context, ref),
              ),
              if (current?.productIdFilter != null)
                ActionChip(
                  label: const Text(
                    'Reset Produk',
                    style: AppTextStyles.caption,
                  ),
                  onPressed: () => ref
                      .read(stockMovementsControllerProvider.notifier)
                      .setFilters(clearProduct: true),
                ),
              for (final t in _types)
                ChoiceChip(
                  label: Text(t.label),
                  selected: current?.typeFilter == t.value,
                  selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: current?.typeFilter == t.value
                        ? AppColors.secondary
                        : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.captionBold.copyWith(
                    color: current?.typeFilter == t.value
                        ? AppColors.secondary
                        : AppColors.text,
                  ),
                  onSelected: (_) => ref
                      .read(stockMovementsControllerProvider.notifier)
                      .setFilters(type: t.value, clearType: t.value == null),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          movementsAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat pergerakan stok...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat pergerakan stok.',
              onRetry: () =>
                  ref.read(stockMovementsControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              if (data.movements.isEmpty) {
                return const StateView.empty(
                  icon: Icons.swap_vert_outlined,
                  message: 'Belum ada riwayat pergerakan stok.',
                );
              }

              return Column(
                children: [
                  for (final m in data.movements) ...[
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
                                  m.productName,
                                  style: AppTextStyles.bodyBold,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              _typeBadge(m.type),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                m.qtyChange > 0
                                    ? '+${m.qtyChange} ${m.productUnit}'
                                    : '${m.qtyChange} ${m.productUnit}',
                                style: AppTextStyles.sectionTitle.copyWith(
                                  color: m.qtyChange >= 0
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                              ),
                              Text(
                                'Stok sesudah: ${m.stockAfter} ${m.productUnit}',
                                style: AppTextStyles.captionBold,
                              ),
                            ],
                          ),
                          if (m.reason != null && m.reason!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Alasan: ${m.reason}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                          if (m.createdAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              formatDateTime(m.createdAt!.toLocal()),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (data.hasMore) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: KButton(
                        text: 'Muat Lagi',
                        variant: KButtonVariant.secondary,
                        fullWidth: false,
                        isLoading: data.isLoadingMore,
                        onPressed: () => ref
                            .read(stockMovementsControllerProvider.notifier)
                            .loadMore(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                ],
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _OpnamesSliverSection extends ConsumerWidget {
  const _OpnamesSliverSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opnamesAsync = ref.watch(stockOpnamesControllerProvider);

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          opnamesAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat riwayat opname...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat riwayat opname.',
              onRetry: () =>
                  ref.read(stockOpnamesControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              if (data.opnames.isEmpty) {
                return const StateView.empty(
                  icon: Icons.fact_check_outlined,
                  message: 'Belum ada riwayat stock opname.',
                );
              }

              return Column(
                children: [
                  for (final op in data.opnames) ...[
                    KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OpnameDetailPage(opnameId: op.id),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Opname #${op.id}',
                                  style: AppTextStyles.bodyBold,
                                ),
                                if (op.createdAt != null)
                                  Text(
                                    formatDateTime(op.createdAt!.toLocal()),
                                    style: AppTextStyles.caption,
                                  ),
                                if (op.note != null && op.note!.isNotEmpty)
                                  Text(
                                    op.note!,
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (op.itemsCount != null)
                                Text(
                                  '${op.itemsCount} item',
                                  style: AppTextStyles.captionBold,
                                ),
                              const Icon(
                                Icons.chevron_right,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (data.hasMore) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: KButton(
                        text: 'Muat Lagi',
                        variant: KButtonVariant.secondary,
                        fullWidth: false,
                        isLoading: data.isLoadingMore,
                        onPressed: () => ref
                            .read(stockOpnamesControllerProvider.notifier)
                            .loadMore(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                ],
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _MovementProductFilterPicker extends ConsumerStatefulWidget {
  const _MovementProductFilterPicker();

  @override
  ConsumerState<_MovementProductFilterPicker> createState() =>
      _MovementProductFilterPickerState();
}

class _MovementProductFilterPickerState
    extends ConsumerState<_MovementProductFilterPicker> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _debouncedQuery = val.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = ref.watch(productSearchProvider(_debouncedQuery));

    return SizedBox(
      height: 320,
      child: Column(
        children: [
          KTextField(
            controller: _searchController,
            hint: 'Cari produk...',
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            autofocus: true,
            onChanged: _onSearchChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: _debouncedQuery.isEmpty
                ? const StateView.empty(
                    icon: Icons.search,
                    message: 'Ketik nama produk untuk memfilter.',
                  )
                : searchAsync.when(
                    loading: () =>
                        const StateView.loading(message: 'Mencari...'),
                    error: (err, _) => StateView.error(
                      message: err is ApiException
                          ? err.message
                          : 'Gagal mencari produk.',
                    ),
                    data: (products) => ListView.separated(
                      itemCount: products.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final p = products[index];
                        return KCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          onTap: () => Navigator.of(context).pop(p),
                          child: Text(p.name, style: AppTextStyles.bodyBold),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
