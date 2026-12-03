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
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/category_controller.dart';
import '../controllers/product_controller.dart';
import '../controllers/supplier_controller.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/supplier_model.dart';
import '../widgets/category_sheet.dart';
import '../widgets/product_card.dart';
import '../widgets/supplier_sheet.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../../../stock/presentation/widgets/purchase_invoice_tab.dart';
import '../../../stock/presentation/widgets/stock_tab.dart';
import 'product_form_page.dart';

/// Halaman utama manajemen Inventori untuk Pemilik Usaha (Dokumen 05 Bagian 4 & 5).
/// Memiliki 3 tab: Produk, Kategori, Supplier.
class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final safeIndex = widget.initialTabIndex.clamp(0, 4);
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: safeIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Inventori'),
        actions: const [NotificationBellButton()],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.secondary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Produk'),
            Tab(text: 'Kategori'),
            Tab(text: 'Supplier'),
            Tab(text: 'Faktur'),
            Tab(text: 'Stok'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProductsTab(),
          _buildCategoriesTab(),
          _buildSuppliersTab(),
          const PurchaseInvoiceTab(),
          const StockTab(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 1: PRODUK
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildProductsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Kolom cari & Tombol Tambah (di luar bagian yang dibangun ulang oleh hasil AsyncValue)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: KTextField(
                  controller: _searchController,
                  hint: 'Cari nama produk atau barcode...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                            ref
                                .read(productControllerProvider.notifier)
                                .search('');
                          },
                        )
                      : null,
                  onChanged: (val) {
                    setState(() {});
                    ref.read(productControllerProvider.notifier).search(val);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.field,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusButton,
                    ),
                  ),
                ),
                icon: const Icon(Icons.add),
                tooltip: 'Tambah Produk',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProductFormPage()),
                  );
                },
              ),
            ],
          ),
        ),

        // 2. Filter Kategori (Chips)
        Consumer(
          builder: (context, ref, _) {
            final selectedCategoryId = ref.watch(
              productControllerProvider.select(
                (s) => s.value?.selectedCategoryId,
              ),
            );
            final categories =
                ref.watch(categoryControllerProvider).value ?? [];

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Kategori'),
                      selected: selectedCategoryId == null,
                      selectedColor: AppColors.secondary,
                      labelStyle: TextStyle(
                        color: selectedCategoryId == null
                            ? AppColors.field
                            : AppColors.text,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        ref
                            .read(productControllerProvider.notifier)
                            .filterCategory(null);
                      },
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ...categories.map((cat) {
                      final isSelected = selectedCategoryId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ChoiceChip(
                          label: Text(cat.name),
                          selected: isSelected,
                          selectedColor: AppColors.secondary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.field
                                : AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            ref
                                .read(productControllerProvider.notifier)
                                .filterCategory(cat.id);
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.xs),

        // 3. Indikator Tipis saat memuat ulang data di atas daftar produk
        Consumer(
          builder: (context, ref, _) {
            final isLoading = ref.watch(
              productControllerProvider.select((s) => s.isLoading),
            );
            if (isLoading) {
              return const LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: AppColors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              );
            }
            return const SizedBox(height: 2);
          },
        ),

        // 4. Konten Daftar Produk (menampilkan data lama saat reload, bukan loading satu layar)
        Expanded(
          child: Consumer(
            builder: (context, ref, _) {
              final productState = ref.watch(productControllerProvider);
              final categories =
                  ref.watch(categoryControllerProvider).value ?? [];
              final categoryMap = {for (var c in categories) c.id: c.name};

              // Bila ada data produk (termasuk saat status reload AsyncLoading dengan previous value)
              if (productState.hasValue) {
                final data = productState.value!;

                if (data.products.isEmpty) {
                  return StateView.empty(
                    message: data.searchQuery.isNotEmpty
                        ? 'Tidak ada produk yang cocok dengan "${data.searchQuery}".'
                        : 'Belum ada produk di inventori.',
                    icon: Icons.inventory_2_outlined,
                    action: KButton(
                      text: 'Tambah Produk Pertama',
                      variant: KButtonVariant.primary,
                      fullWidth: false,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ProductFormPage(),
                          ),
                        );
                      },
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(productControllerProvider.notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    children: [
                      // Metadata Paginasi Ringkas
                      if (data.meta != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            'Menampilkan ${data.products.length} dari ${data.meta!.total} produk',
                            style: AppTextStyles.caption,
                          ),
                        ),

                      // Daftar Kartu Produk
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: data.products.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final p = data.products[index];
                          return ProductCard(
                            product: p,
                            categoryName: categoryMap[p.categoryId],
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProductFormPage(product: p),
                                ),
                              );
                            },
                            onEdit: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProductFormPage(product: p),
                                ),
                              );
                            },
                            onDelete: () => _handleDeleteProduct(p),
                          );
                        },
                      ),

                      // Tombol Muat Lebih Banyak (Paginasi)
                      if (data.meta != null && data.meta!.hasMore) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: data.isLoadingMore
                              ? const CircularProgressIndicator()
                              : KButton(
                                  text: 'Muat Lebih Banyak',
                                  variant: KButtonVariant.secondary,
                                  fullWidth: false,
                                  onPressed: () {
                                    ref
                                        .read(
                                          productControllerProvider.notifier,
                                        )
                                        .loadMore();
                                  },
                                ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                );
              }

              // Loading awal (hanya saat belum ada data sama sekali)
              if (productState.isLoading) {
                return const StateView.loading(
                  message: 'Memuat katalog produk...',
                );
              }

              // Error (jika belum ada data sama sekali)
              if (productState.hasError) {
                final err = productState.error;
                return StateView.error(
                  message: err is ApiException
                      ? err.message
                      : 'Gagal memuat produk.',
                  onRetry: () =>
                      ref.read(productControllerProvider.notifier).refresh(),
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }

  Future<void> _handleDeleteProduct(ProductModel product) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Produk',
      message: 'Apakah Anda yakin ingin menghapus produk "${product.name}"?',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(productControllerProvider.notifier)
            .deleteProduct(product.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Produk "${product.name}" berhasil dihapus.'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e is ApiException ? e.message : 'Gagal menghapus produk.',
              ),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 2: KATEGORI
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCategoriesTab() {
    final categoriesState = ref.watch(categoryControllerProvider);

    return categoriesState.when(
      loading: () =>
          const StateView.loading(message: 'Memuat data kategori...'),
      error: (err, _) => StateView.error(
        message: err is ApiException ? err.message : 'Gagal memuat kategori.',
        onRetry: () => ref.read(categoryControllerProvider.notifier).refresh(),
      ),
      data: (categories) {
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(categoryControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ${categories.length} Kategori',
                    style: AppTextStyles.sectionTitle,
                  ),
                  KButton(
                    text: '+ Tambah Kategori',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () => CategorySheet.show(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (categories.isEmpty)
                StateView.empty(
                  message: 'Belum ada kategori yang dibuat.',
                  icon: Icons.sell_outlined,
                  action: KButton(
                    text: 'Buat Kategori Pertama',
                    variant: KButtonVariant.primary,
                    fullWidth: false,
                    onPressed: () => CategorySheet.show(context),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return KCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.secondaryTint,
                            child: Icon(
                              Icons.sell_outlined,
                              size: 18,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cat.name, style: AppTextStyles.bodyBold),
                                Text(
                                  '${cat.productsCount} produk',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            color: AppColors.secondary,
                            tooltip: 'Edit',
                            onPressed: () =>
                                CategorySheet.show(context, category: cat),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: AppColors.danger,
                            tooltip: 'Hapus',
                            onPressed: () => _handleDeleteCategory(cat),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteCategory(CategoryModel category) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Kategori',
      message:
          'Apakah Anda yakin ingin menghapus kategori "${category.name}"? Kategori yang memiliki produk tidak dapat dihapus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(categoryControllerProvider.notifier)
            .deleteCategory(category.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kategori "${category.name}" berhasil dihapus.'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final message = e is ConflictException
              ? (e.message.isNotEmpty
                    ? e.message
                    : 'Kategori tidak dapat dihapus karena masih digunakan oleh produk.')
              : (e is ApiException ? e.message : 'Gagal menghapus kategori.');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 3: SUPPLIER
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildSuppliersTab() {
    final suppliersState = ref.watch(supplierControllerProvider);

    return suppliersState.when(
      loading: () =>
          const StateView.loading(message: 'Memuat data supplier...'),
      error: (err, _) => StateView.error(
        message: err is ApiException ? err.message : 'Gagal memuat supplier.',
        onRetry: () => ref.read(supplierControllerProvider.notifier).refresh(),
      ),
      data: (suppliers) {
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(supplierControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ${suppliers.length} Supplier',
                    style: AppTextStyles.sectionTitle,
                  ),
                  KButton(
                    text: '+ Tambah Supplier',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () => SupplierSheet.show(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (suppliers.isEmpty)
                StateView.empty(
                  message: 'Belum ada supplier yang terdaftar.',
                  icon: Icons.local_shipping_outlined,
                  action: KButton(
                    text: 'Tambah Supplier Pertama',
                    variant: KButtonVariant.primary,
                    fullWidth: false,
                    onPressed: () => SupplierSheet.show(context),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: suppliers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final sup = suppliers[index];
                    return KCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.secondaryTint,
                            child: Icon(
                              Icons.local_shipping_outlined,
                              size: 18,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sup.name, style: AppTextStyles.bodyBold),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.phone_outlined,
                                      size: 12,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      sup.phone ?? 'Tanpa nomor',
                                      style: AppTextStyles.caption,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    KBadge(
                                      text: '${sup.leadTimeDays} hari',
                                      variant: KBadgeVariant.neutral,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            color: AppColors.secondary,
                            tooltip: 'Edit',
                            onPressed: () =>
                                SupplierSheet.show(context, supplier: sup),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: AppColors.danger,
                            tooltip: 'Hapus',
                            onPressed: () => _handleDeleteSupplier(sup),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteSupplier(SupplierModel supplier) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Supplier',
      message:
          'Apakah Anda yakin ingin menghapus supplier "${supplier.name}"? Supplier yang terhubung ke produk tidak dapat dihapus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(supplierControllerProvider.notifier)
            .deleteSupplier(supplier.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Supplier "${supplier.name}" berhasil dihapus.'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final message = e is ConflictException
              ? (e.message.isNotEmpty
                    ? e.message
                    : 'Supplier tidak dapat dihapus karena masih digunakan oleh produk.')
              : (e is ApiException ? e.message : 'Gagal menghapus supplier.');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}
