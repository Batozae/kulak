import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../catalog/data/models/product_model.dart';
import '../../../catalog/presentation/controllers/product_search_provider.dart';
import '../../domain/entities/stock_opname.dart';
import '../controllers/stock_controller.dart';

class _OpnameItemRow {
  final int productId;
  final String productName;
  final String unit;
  final int systemQty;
  final TextEditingController countedController;
  final TextEditingController reasonController;

  _OpnameItemRow({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.systemQty,
  }) : countedController = TextEditingController(text: systemQty.toString()),
       reasonController = TextEditingController();

  int get countedQty => int.tryParse(countedController.text.trim()) ?? 0;
  int get diff => countedQty - systemQty;

  void dispose() {
    countedController.dispose();
    reasonController.dispose();
  }
}

/// Halaman buat Stock Opname baru (POST /stock/opnames).
class OpnameFormPage extends ConsumerStatefulWidget {
  const OpnameFormPage({super.key});

  @override
  ConsumerState<OpnameFormPage> createState() => _OpnameFormPageState();
}

class _OpnameFormPageState extends ConsumerState<OpnameFormPage> {
  final _noteController = TextEditingController();
  final List<_OpnameItemRow> _items = [];

  bool _isSubmitting = false;
  String? _itemsError;
  String? _generalError;
  Map<String, String> _rowErrors = {};

  @override
  void dispose() {
    _noteController.dispose();
    for (final row in _items) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _openProductPicker() async {
    final excluded = _items.map((e) => e.productId).toSet();
    final selected = await KBottomSheet.show<ProductModel>(
      context: context,
      title: 'Pilih Produk Opname',
      blur: false,
      child: _OpnameProductPicker(excludedIds: excluded),
    );
    if (selected == null || !mounted) return;

    setState(() {
      _items.add(
        _OpnameItemRow(
          productId: selected.id,
          productName: selected.name,
          unit: selected.unit,
          systemQty: selected.stockQty,
        ),
      );
      _itemsError = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final rowErrs = <String, String>{};
    if (_items.isEmpty) {
      setState(() => _itemsError = 'Minimal 1 produk wajib dipilih.');
      return;
    }

    for (var i = 0; i < _items.length; i++) {
      final row = _items[i];
      if (row.countedController.text.trim().isEmpty) {
        rowErrs['items.$i.counted_qty'] = 'Hitungan fisik wajib diisi.';
      }
      if (row.diff != 0 && row.reasonController.text.trim().isEmpty) {
        rowErrs['items.$i.reason'] = 'Alasan wajib diisi bila ada selisih.';
      }
    }

    if (rowErrs.isNotEmpty) {
      setState(() => _rowErrors = rowErrs);
      return;
    }

    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Simpan Stock Opname?',
      message: 'Stok sistem akan dibaca ulang saat pengiriman dan hasil opname bersifat final.',
      confirmLabel: 'Simpan Opname',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _rowErrors = {};
      _generalError = null;
      _itemsError = null;
    });

    try {
      final created = await ref
          .read(stockOpnamesControllerProvider.notifier)
          .createOpname(
            note: _noteController.text,
            items: _items
                .map(
                  (r) => (
                    productId: r.productId,
                    countedQty: r.countedQty,
                    reason: r.reasonController.text.trim().isEmpty
                        ? null
                        : r.reasonController.text.trim(),
                  ),
                )
                .toList(),
          );
      if (!mounted) return;
      Navigator.of(context).pop<StockOpname>(created);
    } on ValidationException catch (e) {
      if (!mounted) return;
      final serverRowErrs = <String, String>{};
      e.fieldErrors.forEach((key, messages) {
        if (key.startsWith('items.') && messages.isNotEmpty) {
          serverRowErrs[key] = messages.first;
        }
      });
      setState(() {
        _isSubmitting = false;
        _itemsError = e.firstErrorFor('items');
        _rowErrors = serverRowErrs;
        if (_itemsError == null && serverRowErrs.isEmpty) {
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
        _generalError = 'Gagal menyimpan stock opname.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('Buat Stock Opname')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Expanded(
                          child: Text(
                            'Stok sistem dibaca ulang oleh server saat dikirim. Hasil opname bersifat final dan langsung menyesuaikan stok.',
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (_generalError != null) ...[
                    Text(
                      _generalError!,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],

                  KTextField(
                    controller: _noteController,
                    label: 'Catatan Opname (Opsional)',
                    hint: 'Contoh: Opname rak minuman mingguan',
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Produk Diopname (Boleh Sebagian)',
                          style: AppTextStyles.sectionTitle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      KButton(
                        text: 'Tambah',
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
                      icon: Icons.fact_check_outlined,
                      message: 'Belum ada produk dipilih. Tekan Tambah untuk memilih produk.',
                    )
                  else
                    for (var i = 0; i < _items.length; i++) ...[
                      _OpnameRowCard(
                        row: _items[i],
                        countedError: _rowErrors['items.$i.counted_qty'],
                        reasonError: _rowErrors['items.$i.reason'],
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

          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.outline)),
            ),
            child: KButton(
              text: 'Simpan Opname',
              icon: Icons.check_circle_outline,
              variant: KButtonVariant.primary,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpnameRowCard extends StatelessWidget {
  const _OpnameRowCard({
    required this.row,
    this.countedError,
    this.reasonError,
    required this.onChanged,
    required this.onRemove,
  });

  final _OpnameItemRow row;
  final String? countedError;
  final String? reasonError;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final diff = row.diff;
    final diffText = diff > 0 ? '+$diff' : '$diff';
    final diffColor = diff == 0
        ? AppColors.textMuted
        : diff > 0
        ? AppColors.success
        : AppColors.danger;

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.productName, style: AppTextStyles.bodyBold),
                    Text(
                      'Stok sistem saat ini: ${row.systemQty} ${row.unit}',
                      style: AppTextStyles.caption,
                    ),
                  ],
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
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: KTextField(
                  controller: row.countedController,
                  label: 'Hitungan Fisik (${row.unit})',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: countedError,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Selisih', style: AppTextStyles.caption),
                    Text(
                      diffText,
                      style: AppTextStyles.sectionTitle.copyWith(
                        color: diffColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          KTextField(
            controller: row.reasonController,
            label: diff != 0 ? 'Alasan Selisih (Wajib)' : 'Alasan (Opsional)',
            hint: 'Contoh: Barang hilang / salah hitung',
            errorText: reasonError,
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}

class _OpnameProductPicker extends ConsumerStatefulWidget {
  const _OpnameProductPicker({required this.excludedIds});

  final Set<int> excludedIds;

  @override
  ConsumerState<_OpnameProductPicker> createState() =>
      _OpnameProductPickerState();
}

class _OpnameProductPickerState extends ConsumerState<_OpnameProductPicker> {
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
      height: 360,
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
                      if (products.isEmpty) {
                        return const StateView.empty(
                          icon: Icons.inventory_2_outlined,
                          message: 'Produk tidak ditemukan.',
                        );
                      }
                      return ListView.separated(
                        itemCount: products.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final p = products[index];
                          final already = widget.excludedIds.contains(p.id);
                          return Opacity(
                            opacity: already ? 0.5 : 1.0,
                            child: KCard(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              onTap: already
                                  ? null
                                  : () => Navigator.of(context).pop(p),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: AppTextStyles.bodyBold,
                                        ),
                                        Text(
                                          'Stok sistem: ${p.stockQty} ${p.unit}',
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (already)
                                    const Text(
                                      'Sudah dipilih',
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
