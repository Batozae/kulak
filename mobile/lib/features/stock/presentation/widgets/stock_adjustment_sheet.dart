import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../catalog/data/models/product_model.dart';
import '../../../catalog/presentation/controllers/product_search_provider.dart';
import '../controllers/stock_controller.dart';

/// Bottom sheet pengurangan stok manual (POST /stock/adjustments).
class StockAdjustmentSheet extends ConsumerStatefulWidget {
  const StockAdjustmentSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return KBottomSheet.show<bool>(
      context: context,
      title: 'Kurangi Stok',
      blur: false,
      child: const StockAdjustmentSheet(),
    );
  }

  @override
  ConsumerState<StockAdjustmentSheet> createState() =>
      _StockAdjustmentSheetState();
}

class _StockAdjustmentSheetState extends ConsumerState<StockAdjustmentSheet> {
  final _searchController = TextEditingController();
  final _qtyController = TextEditingController();
  final _reasonController = TextEditingController();

  Timer? _debounce;
  String _debouncedQuery = '';
  ProductModel? _selectedProduct;
  bool _isSubmitting = false;

  String? _productError;
  String? _qtyError;
  String? _reasonError;
  String? _generalError;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _qtyController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() => _debouncedQuery = val.trim());
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final reason = _reasonController.text.trim();

    setState(() {
      _productError = _selectedProduct == null ? 'Produk wajib dipilih.' : null;
      _qtyError = qty <= 0 ? 'Jumlah pengurangan harus lebih dari 0.' : null;
      _reasonError = reason.isEmpty ? 'Alasan pengurangan wajib diisi.' : null;
      _generalError = null;
    });

    if (_productError != null || _qtyError != null || _reasonError != null) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(stockMovementsControllerProvider.notifier)
          .adjustStock(
            productId: _selectedProduct!.id,
            qty: qty,
            reason: reason,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _productError = e.firstErrorFor('product_id');
        _qtyError = e.firstErrorFor('qty');
        _reasonError = e.firstErrorFor('reason');
        if (_productError == null &&
            _qtyError == null &&
            _reasonError == null) {
          _generalError = e.message;
        }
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
        _generalError = 'Gagal mengurangi stok. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = ref.watch(productSearchProvider(_debouncedQuery));

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_generalError != null) ...[
            Text(
              _generalError!,
              style: AppTextStyles.body.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          if (_selectedProduct == null) ...[
            KTextField(
              controller: _searchController,
              label: 'Pilih Produk',
              hint: 'Ketik nama produk atau barcode...',
              prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              errorText: _productError,
              onChanged: _onSearchChanged,
            ),
            if (_debouncedQuery.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: searchAsync.when(
                  loading: () => const StateView.loading(message: 'Mencari...'),
                  error: (err, _) => StateView.error(
                    message: err is ApiException
                        ? err.message
                        : 'Gagal mencari produk.',
                  ),
                  data: (products) {
                    if (products.isEmpty) {
                      return const StateView.empty(
                        icon: Icons.inventory_2_outlined,
                        message: 'Produk tidak ditemukan.',
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: products.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final p = products[index];
                        return KCard(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          onTap: () => setState(() {
                            _selectedProduct = p;
                            _productError = null;
                          }),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: AppTextStyles.bodyBold,
                                ),
                              ),
                              Text(
                                'Stok: ${p.stockQty} ${p.unit}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ] else
            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedProduct!.name,
                          style: AppTextStyles.bodyBold,
                        ),
                        Text(
                          'Stok saat ini: ${_selectedProduct!.stockQty} ${_selectedProduct!.unit}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() => _selectedProduct = null),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _qtyController,
            label: 'Jumlah Pengurangan',
            hint: 'Minimal 1',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            errorText: _qtyError,
            onChanged: (_) => setState(() => _qtyError = null),
          ),
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _reasonController,
            label: 'Alasan (Wajib)',
            hint: 'Contoh: Barang rusak / kedaluwarsa',
            errorText: _reasonError,
            onChanged: (_) => setState(() => _reasonError = null),
          ),
          const SizedBox(height: AppSpacing.lg),
          KButton(
            text: 'Kurangi Stok',
            icon: Icons.remove_circle_outline,
            variant: KButtonVariant.danger,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
