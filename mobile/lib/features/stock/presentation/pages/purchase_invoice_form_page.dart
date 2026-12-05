import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../catalog/data/models/product_model.dart';
import '../../../catalog/presentation/controllers/product_search_provider.dart';
import '../../../catalog/presentation/controllers/supplier_controller.dart';
import '../../domain/entities/purchase_invoice.dart';
import '../controllers/purchase_invoice_controller.dart';

class _DraftItemRow {
  final int productId;
  final String productName;
  final String unit;
  final TextEditingController qtyController;
  final TextEditingController unitCostController;

  _DraftItemRow({
    required this.productId,
    required this.productName,
    required this.unit,
    required int qty,
    required int unitCost,
  }) : qtyController = TextEditingController(text: qty.toString()),
       unitCostController = TextEditingController(
         text: formatRupiahInput(unitCost),
       );

  int get qty => int.tryParse(qtyController.text.trim()) ?? 0;
  int get unitCost => parseRupiahInput(unitCostController.text) ?? 0;
  int get subtotal => qty * unitCost;

  void dispose() {
    qtyController.dispose();
    unitCostController.dispose();
  }
}

/// Halaman buat / ubah draft faktur pembelian (khusus Pemilik).
class PurchaseInvoiceFormPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceFormPage({super.key, this.existingInvoice});

  final PurchaseInvoice? existingInvoice;

  @override
  ConsumerState<PurchaseInvoiceFormPage> createState() =>
      _PurchaseInvoiceFormPageState();
}

class _PurchaseInvoiceFormPageState
    extends ConsumerState<PurchaseInvoiceFormPage> {
  final _referenceController = TextEditingController();
  final List<_DraftItemRow> _items = [];

  int? _supplierId;
  late DateTime _invoiceDate;
  bool _isSubmitting = false;

  String? _supplierError;
  String? _dateError;
  String? _referenceError;
  String? _itemsError;
  String? _generalError;
  Map<String, String> _rowErrors = {};

  bool get _isEdit => widget.existingInvoice != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingInvoice;
    if (existing != null) {
      _supplierId = existing.supplier?.id;
      _invoiceDate = DateTime.tryParse(existing.invoiceDate) ?? DateTime.now();
      _referenceController.text = existing.referenceNo ?? '';
      for (final item in existing.items) {
        _items.add(
          _DraftItemRow(
            productId: item.productId,
            productName: item.productName,
            unit: item.unit,
            qty: item.qty,
            unitCost: item.unitCost,
          ),
        );
      }
    } else {
      _invoiceDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    _referenceController.dispose();
    for (final row in _items) {
      row.dispose();
    }
    super.dispose();
  }

  int get _displayTotal => _items.fold(0, (sum, r) => sum + r.subtotal);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _invoiceDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _openProductPicker() async {
    final existingIds = _items.map((e) => e.productId).toSet();
    final selected = await KBottomSheet.show<ProductModel>(
      context: context,
      title: 'Tambah Produk',
      blur: false,
      child: _ProductSearchPicker(excludedProductIds: existingIds),
    );

    if (selected == null || !mounted) return;
    if (existingIds.contains(selected.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Satu produk hanya dapat dimasukkan sekali per faktur.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() {
      _items.add(
        _DraftItemRow(
          productId: selected.id,
          productName: selected.name,
          unit: selected.unit,
          qty: 1,
          unitCost: selected.avgCost ?? 0,
        ),
      );
      _itemsError = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    setState(() {
      _supplierError = _supplierId == null ? 'Supplier wajib dipilih.' : null;
      _dateError = null;
      _referenceError = null;
      _itemsError = _items.isEmpty
          ? 'Minimal 1 item produk wajib ditambahkan.'
          : null;
      _generalError = null;
      _rowErrors = {};
    });

    if (_supplierError != null || _itemsError != null) return;

    final formattedDate = DateFormat('yyyy-MM-dd').format(_invoiceDate);
    final payloadItems = _items
        .map((r) => (productId: r.productId, qty: r.qty, unitCost: r.unitCost))
        .toList();

    setState(() => _isSubmitting = true);

    try {
      final controller = ref.read(
        purchaseInvoiceListControllerProvider.notifier,
      );
      final PurchaseInvoice saved;
      if (_isEdit) {
        saved = await controller.updateInvoice(
          widget.existingInvoice!.id,
          supplierId: _supplierId!,
          invoiceDate: formattedDate,
          referenceNo: _referenceController.text,
          items: payloadItems,
        );
      } else {
        saved = await controller.createInvoice(
          supplierId: _supplierId!,
          invoiceDate: formattedDate,
          referenceNo: _referenceController.text,
          items: payloadItems,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ValidationException catch (e) {
      if (!mounted) return;
      final rowErrs = <String, String>{};
      e.fieldErrors.forEach((key, messages) {
        if (key.startsWith('items.') && messages.isNotEmpty) {
          rowErrs[key] = messages.first;
        }
      });
      setState(() {
        _isSubmitting = false;
        _supplierError = e.firstErrorFor('supplier_id');
        _dateError = e.firstErrorFor('invoice_date');
        _referenceError = e.firstErrorFor('reference_no');
        _itemsError = e.firstErrorFor('items');
        _rowErrors = rowErrs;
        if (_supplierError == null &&
            _dateError == null &&
            _referenceError == null &&
            _itemsError == null &&
            rowErrs.isEmpty) {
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
        _generalError = 'Gagal menyimpan draf faktur. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(suppliersProvider);

    return AppScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Draf Faktur' : 'Buat Faktur Pembelian'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_generalError != null) ...[
                    KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        _generalError!,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Dropdown Supplier
                  const Text('Supplier', style: AppTextStyles.bodyBold),
                  const SizedBox(height: AppSpacing.xs),
                  DropdownButtonFormField<int>(
                    initialValue: _supplierId,
                    decoration: InputDecoration(
                      hintText: 'Pilih supplier',
                      filled: true,
                      fillColor: AppColors.field,
                      errorText: _supplierError,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusButton,
                        ),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                    ),
                    items: suppliers
                        .map(
                          (s) => DropdownMenuItem<int>(
                            value: s.id,
                            child: Text(s.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() {
                      _supplierId = val;
                      _supplierError = null;
                    }),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Tanggal Faktur
                  const Text('Tanggal Faktur', style: AppTextStyles.bodyBold),
                  const SizedBox(height: AppSpacing.xs),
                  InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.field,
                        errorText: _dateError,
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusButton,
                          ),
                          borderSide: const BorderSide(
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                      child: Text(
                        formatDate(_invoiceDate),
                        style: AppTextStyles.body,
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  KTextField(
                    controller: _referenceController,
                    label: 'No. Referensi (Opsional)',
                    hint: 'Contoh: SJ-2026-001',
                    errorText: _referenceError,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daftar Item',
                        style: AppTextStyles.sectionTitle,
                      ),
                      KButton(
                        text: 'Tambah Item',
                        icon: Icons.add,
                        variant: KButtonVariant.secondary,
                        fullWidth: false,
                        onPressed: _openProductPicker,
                      ),
                    ],
                  ),
                  if (_itemsError != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _itemsError!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),

                  if (_items.isEmpty)
                    const StateView.empty(
                      icon: Icons.inventory_2_outlined,
                      message: 'Belum ada produk ditambahkan. Tekan Tambah Item untuk memilih produk.',
                    )
                  else
                    for (var i = 0; i < _items.length; i++) ...[
                      _InvoiceItemCard(
                        index: i,
                        row: _items[i],
                        qtyError: _rowErrors['items.$i.qty'],
                        costError: _rowErrors['items.$i.unit_cost'],
                        productError: _rowErrors['items.$i.product_id'],
                        onChanged: () => setState(() {}),
                        onRemove: () => setState(() {
                          final removed = _items.removeAt(i);
                          removed.dispose();
                        }),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                ],
              ),
            ),
          ),

          // Footer Total & Simpan Draft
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Perkiraan Total',
                      style: AppTextStyles.sectionTitle,
                    ),
                    MoneyText(
                      amount: _displayTotal,
                      style: AppTextStyles.totalAmount,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                KButton(
                  text: 'Simpan Draf',
                  icon: Icons.save_outlined,
                  variant: KButtonVariant.primary,
                  isLoading: _isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceItemCard extends StatelessWidget {
  const _InvoiceItemCard({
    required this.index,
    required this.row,
    this.qtyError,
    this.costError,
    this.productError,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _DraftItemRow row;
  final String? qtyError;
  final String? costError;
  final String? productError;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.productName,
                  style: AppTextStyles.bodyBold,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                  size: 20,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
          if (productError != null) ...[
            Text(
              productError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: KTextField(
                  controller: row.qtyController,
                  label: 'Qty (${row.unit})',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: qtyError,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: KTextField(
                  controller: row.unitCostController,
                  label: 'Harga Beli',
                  isRupiah: true,
                  errorText: costError,
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal', style: AppTextStyles.caption),
              MoneyText(amount: row.subtotal),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductSearchPicker extends ConsumerStatefulWidget {
  const _ProductSearchPicker({required this.excludedProductIds});

  final Set<int> excludedProductIds;

  @override
  ConsumerState<_ProductSearchPicker> createState() =>
      _ProductSearchPickerState();
}

class _ProductSearchPickerState extends ConsumerState<_ProductSearchPicker> {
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
      if (mounted) {
        setState(() => _debouncedQuery = val.trim());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = ref.watch(productSearchProvider(_debouncedQuery));

    return SizedBox(
      height: 380,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KTextField(
            controller: _searchController,
            hint: 'Ketik nama produk atau barcode...',
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            autofocus: true,
            onChanged: _onSearchChanged,
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _debouncedQuery.isEmpty
                ? const StateView.empty(
                    icon: Icons.search,
                    message: 'Ketik kata kunci untuk mencari produk.',
                  )
                : searchAsync.when(
                    loading: () =>
                        const StateView.loading(message: 'Mencari produk...'),
                    error: (err, _) => StateView.error(
                      message: err is ApiException
                          ? err.message
                          : 'Gagal mencari produk.',
                    ),
                    data: (products) {
                      final active = products.where((p) => p.isActive).toList();
                      if (active.isEmpty) {
                        return const StateView.empty(
                          icon: Icons.inventory_2_outlined,
                          message: 'Produk tidak ditemukan.',
                        );
                      }

                      return ListView.separated(
                        itemCount: active.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final product = active[index];
                          final alreadyAdded = widget.excludedProductIds
                              .contains(product.id);
                          return Opacity(
                            opacity: alreadyAdded ? 0.5 : 1.0,
                            child: KCard(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              onTap: alreadyAdded
                                  ? null
                                  : () => Navigator.of(context).pop(product),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          style: AppTextStyles.bodyBold,
                                        ),
                                        Text(
                                          'Stok: ${product.stockQty} ${product.unit} │ Modal avg: ${formatRupiah(product.avgCost ?? 0)}',
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (alreadyAdded)
                                    const Text(
                                      'Sudah ada',
                                      style: AppTextStyles.caption,
                                    )
                                  else
                                    const Icon(
                                      Icons.add_circle_outline,
                                      color: AppColors.secondary,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
