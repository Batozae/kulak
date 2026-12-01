import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../../../shift/presentation/controllers/current_shift_controller.dart';
import '../../domain/entities/cashier_product.dart';
import '../controllers/cart_controller.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/pos_catalog_controller.dart';
import '../widgets/payment_sheet.dart';
import '../widgets/payment_success_dialog.dart';
import '../widgets/pos_cart_panel.dart';
import '../widgets/pos_product_card.dart';

/// Layar Jual (POS) khusus Kasir (Dokumen 05 Bagian 4 & 5, Dokumen 02 §9).
class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _searchController = TextEditingController();
  bool _hasSearchText = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  void _addProductToCart(CashierProduct product) {
    final warning = ref
        .read(cartControllerProvider.notifier)
        .addProduct(product);
    if (warning != null) {
      _showSnackBar(warning, isError: true);
    }
  }

  Future<void> _onSearchSubmitted(String rawValue) async {
    final barcode = rawValue.trim();
    if (barcode.isEmpty) return;

    try {
      final results = await ref
          .read(posCatalogControllerProvider.notifier)
          .searchByBarcode(barcode);
      if (!mounted) return;

      if (results.length == 1) {
        final product = results.first;
        final warning = ref
            .read(cartControllerProvider.notifier)
            .addProduct(product);
        if (warning != null) {
          _showSnackBar(warning, isError: true);
        } else {
          _showSnackBar('${product.name} ditambahkan ke keranjang.');
        }
        _searchController.clear();
        setState(() => _hasSearchText = false);
        ref
            .read(posCatalogControllerProvider.notifier)
            .search('', debounceDuration: Duration.zero);
      } else if (results.isEmpty) {
        _showSnackBar(
          'Produk dengan barcode "$barcode" tidak ditemukan.',
          isError: true,
        );
      }
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal mencari barcode.', isError: true);
    }
  }

  Future<void> _handlePay({bool closeSheetFirst = false}) async {
    if (closeSheetFirst && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    final startRes = await ref
        .read(checkoutControllerProvider.notifier)
        .startPayment();
    if (!mounted) return;

    if (startRes.errorMessage != null) {
      _showSnackBar(startRes.errorMessage!, isError: true);
      return;
    }

    final pendingSale = startRes.sale;
    if (pendingSale == null) return;

    final sheetRes = await PaymentSheet.show(
      context,
      pendingSale: pendingSale,
    );
    if (!mounted) return;

    if (sheetRes?.completedSale != null) {
      await PaymentSuccessDialog.show(
        context,
        sale: sheetRes!.completedSale!,
      );
      return;
    }

    if (sheetRes?.stockConflictMessage != null) {
      _showSnackBar(sheetRes!.stockConflictMessage!, isError: true);
      return;
    }

    // Sheet ditutup tanpa membayar -> batalkan transaksi pending di server
    await ref
        .read(checkoutControllerProvider.notifier)
        .cancelPendingSale(pendingSale.id);
  }

  Future<void> _handleHold({bool closeSheetFirst = false}) async {
    final res = await ref
        .read(checkoutControllerProvider.notifier)
        .holdTransaction();
    if (!mounted) return;

    if (res.errorMessage != null) {
      _showSnackBar(res.errorMessage!, isError: true);
      return;
    }

    if (res.sale != null) {
      if (closeSheetFirst && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      _showSnackBar('Transaksi ditunda berhasil disimpan.');
    }
  }

  void _openMobileCartSheet() {
    KBottomSheet.show<void>(
      context: context,
      title: 'Keranjang Belanja',
      blur: false,
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: PosCartPanel(
          isInSheet: true,
          onWarning: (msg) => _showSnackBar(msg, isError: true),
          onHoldPressed: () => _handleHold(closeSheetFirst: true),
          onPayPressed: () => _handlePay(closeSheetFirst: true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shiftAsync = ref.watch(currentShiftControllerProvider);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Jual'),
        actions: const [NotificationBellButton()],
      ),
      body: shiftAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memeriksa status shift...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat status shift.',
          onRetry: () =>
              ref.read(currentShiftControllerProvider.notifier).refresh(),
        ),
        data: (shift) {
          if (shift == null) {
            return StateView.empty(
              icon: Icons.schedule_outlined,
              message:
                  'Belum ada shift terbuka. Buka shift terlebih dahulu untuk mulai bertransaksi.',
              action: KButton(
                text: 'Buka Shift',
                icon: Icons.lock_open_outlined,
                variant: KButtonVariant.primary,
                fullWidth: false,
                onPressed: () => context.go('/shift'),
              ),
            );
          }

          final isDualPanel =
              MediaQuery.of(context).size.width > AppSpacing.dualPanelBreakpoint;

          if (isDualPanel) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildCatalogPanel()),
                SizedBox(
                  width: 380,
                  child: PosCartPanel(
                    onWarning: (msg) => _showSnackBar(msg, isError: true),
                    onHoldPressed: _handleHold,
                    onPayPressed: _handlePay,
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildCatalogPanel()),
              _MobileCartBar(onOpenCart: _openMobileCartSheet),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCatalogPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kolom cari berada di luar Consumer/AsyncValue agar fokus tidak hilang saat mengetik
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: KTextField(
            controller: _searchController,
            hint: 'Cari nama produk atau pindai barcode (Enter)...',
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            suffixIcon: _hasSearchText
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _hasSearchText = false);
                      ref
                          .read(posCatalogControllerProvider.notifier)
                          .search('', debounceDuration: Duration.zero);
                    },
                  )
                : null,
            onChanged: (value) {
              setState(() => _hasSearchText = value.isNotEmpty);
              ref.read(posCatalogControllerProvider.notifier).search(value);
            },
            onSubmitted: _onSearchSubmitted,
          ),
        ),

        // Chip filter kategori
        _CategoryFilterBar(),

        // Daftar/Grid Produk
        Expanded(
          child: _PosProductGrid(onProductTap: _addProductToCart),
        ),
      ],
    );
  }
}

class _CategoryFilterBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(posCategoriesProvider);
    final selectedId = ref.watch(
      posCatalogControllerProvider.select((s) => s.value?.selectedCategoryId),
    );

    return categoriesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (categories) {
        if (categories.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: selectedId == null,
                  selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selectedId == null
                        ? AppColors.secondary
                        : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.captionBold.copyWith(
                    color: selectedId == null
                        ? AppColors.secondary
                        : AppColors.text,
                  ),
                  onSelected: (_) => ref
                      .read(posCatalogControllerProvider.notifier)
                      .filterCategory(null),
                ),
              ),
              ...categories.map((cat) {
                final isSelected = selectedId == cat.id;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(cat.name),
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
                        .read(posCatalogControllerProvider.notifier)
                        .filterCategory(cat.id),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _PosProductGrid extends ConsumerWidget {
  const _PosProductGrid({required this.onProductTap});

  final ValueChanged<CashierProduct> onProductTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(posCatalogControllerProvider);
    final cartItems = ref.watch(cartControllerProvider.select((s) => s.items));
    final qtyByProductId = {
      for (final item in cartItems) item.product.id: item.qty,
    };

    return catalogAsync.when(
      loading: () => const StateView.loading(message: 'Memuat katalog...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat daftar produk.',
        onRetry: () => ref.read(posCatalogControllerProvider.notifier).refresh(),
      ),
      data: (catalog) {
        return Column(
          children: [
            if (catalog.isRefreshing)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.secondary,
                backgroundColor: AppColors.outline,
              ),
            Expanded(
              child: catalog.products.isEmpty
                  ? StateView.empty(
                      icon: Icons.inventory_2_outlined,
                      message: catalog.searchQuery.isNotEmpty
                          ? 'Produk "${catalog.searchQuery}" tidak ditemukan.'
                          : 'Belum ada produk tersedia.',
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth > 680
                            ? 3
                            : constraints.maxWidth > 420
                            ? 2
                            : 1;

                        return RefreshIndicator(
                          onRefresh: () => ref
                              .read(posCatalogControllerProvider.notifier)
                              .refresh(),
                          child: GridView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: AppSpacing.md,
                                  crossAxisSpacing: AppSpacing.md,
                                  mainAxisExtent: 120,
                                ),
                            itemCount:
                                catalog.products.length +
                                (catalog.hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= catalog.products.length) {
                                return Center(
                                  child: KButton(
                                    text: 'Muat Lagi',
                                    variant: KButtonVariant.secondary,
                                    fullWidth: false,
                                    isLoading: catalog.isLoadingMore,
                                    onPressed: () => ref
                                        .read(
                                          posCatalogControllerProvider.notifier,
                                        )
                                        .loadMore(),
                                  ),
                                );
                              }
                              final product = catalog.products[index];
                              return PosProductCard(
                                product: product,
                                inCartQty: qtyByProductId[product.id] ?? 0,
                                onTap: () => onProductTap(product),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _MobileCartBar extends ConsumerWidget {
  const _MobileCartBar({required this.onOpenCart});

  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.outline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${cart.totalQty} item di keranjang',
                  style: AppTextStyles.caption,
                ),
                MoneyText(
                  amount: cart.subtotal,
                  textAlign: TextAlign.left,
                  style: AppTextStyles.sectionTitle,
                ),
              ],
            ),
          ),
          KButton(
            text: 'Keranjang',
            icon: Icons.shopping_cart_outlined,
            variant: KButtonVariant.primary,
            fullWidth: false,
            onPressed: onOpenCart,
          ),
        ],
      ),
    );
  }
}
