import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../controllers/category_controller.dart';
import '../controllers/product_controller.dart';
import '../controllers/supplier_controller.dart';
import '../../data/models/product_model.dart';
import '../widgets/product_image.dart';

/// Halaman Tambah / Edit Produk (Dokumen 05 Bagian 5).
/// Stok tidak dapat diubah di sini (diatur melalui faktur pembelian atau stok opname).
class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.product});

  final ProductModel? product;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _sellPriceController;
  late final TextEditingController _avgCostController;
  late final TextEditingController _minStockController;
  late final TextEditingController _unitController;

  int? _selectedCategoryId;
  int? _selectedSupplierId;

  Uint8List? _pickedImageBytes;
  String? _pickedImageFilename;
  bool _removeExistingImage = false;

  String? _nameError;
  String? _categoryError;
  String? _barcodeError;
  String? _sellPriceError;
  String? _avgCostError;
  String? _minStockError;
  String? _unitError;
  String? _generalError;
  bool _isLoading = false;

  bool get isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _sellPriceController = TextEditingController(
      text: p != null ? formatRupiahInput(p.sellPrice) : '',
    );
    _avgCostController = TextEditingController(
      text: p?.avgCost != null ? formatRupiahInput(p!.avgCost!) : '',
    );
    _minStockController = TextEditingController(
      text: p?.minStock != null ? p!.minStock.toString() : '',
    );
    _unitController = TextEditingController(text: p?.unit ?? 'pcs');

    _selectedCategoryId = p?.categoryId;
    _selectedSupplierId = p?.supplierId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _sellPriceController.dispose();
    _avgCostController.dispose();
    _minStockController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        setState(() {
          _pickedImageBytes = bytes;
          _pickedImageFilename = file.name;
          _removeExistingImage = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gagal memilih gambar.')));
    }
  }

  void _clearErrors() {
    setState(() {
      _nameError = null;
      _categoryError = null;
      _barcodeError = null;
      _sellPriceError = null;
      _avgCostError = null;
      _minStockError = null;
      _unitError = null;
      _generalError = null;
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    _clearErrors();

    final name = _nameController.text.trim();
    final barcode = _barcodeController.text.trim();
    final sellPriceText = _sellPriceController.text.trim();
    final avgCostText = _avgCostController.text.trim();
    final minStockText = _minStockController.text.trim();
    final unit = _unitController.text.trim();

    bool hasError = false;
    if (name.isEmpty) {
      _nameError = 'Nama produk wajib diisi.';
      hasError = true;
    }

    if (_selectedCategoryId == null) {
      _categoryError = 'Kategori wajib dipilih.';
      hasError = true;
    }

    final sellPrice = parseRupiahInput(sellPriceText);
    if (sellPriceText.isEmpty || sellPrice == null || sellPrice < 0) {
      _sellPriceError = 'Harga jual wajib diisi angka valid.';
      hasError = true;
    }

    int? avgCost;
    if (avgCostText.isNotEmpty) {
      avgCost = parseRupiahInput(avgCostText);
      if (avgCost == null || avgCost < 0) {
        _avgCostError = 'Harga modal harus berupa angka positif.';
        hasError = true;
      }
    }

    int? minStock;
    if (minStockText.isNotEmpty) {
      minStock = int.tryParse(minStockText);
      if (minStock == null || minStock < 0) {
        _minStockError = 'Stok minimum harus berupa angka positif.';
        hasError = true;
      }
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);

    final payload = <String, dynamic>{
      'name': name,
      'category_id': _selectedCategoryId,
      'sell_price': sellPrice,
      'unit': unit.isNotEmpty ? unit : 'pcs',
      if (barcode.isNotEmpty) 'barcode': barcode else 'barcode': null,
      if (_selectedSupplierId != null)
        'supplier_id': _selectedSupplierId
      else
        'supplier_id': null,
      'avg_cost': ?avgCost,
      'min_stock': ?minStock,
    };

    try {
      if (isEdit) {
        await ref
            .read(productControllerProvider.notifier)
            .updateProduct(
              widget.product!.id,
              payload,
              imageBytes: _pickedImageBytes,
              imageFilename: _pickedImageFilename,
              deleteImage: _removeExistingImage,
            );
      } else {
        await ref
            .read(productControllerProvider.notifier)
            .createProduct(
              payload,
              imageBytes: _pickedImageBytes,
              imageFilename: _pickedImageFilename,
            );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ValidationException catch (e) {
      setState(() {
        _nameError = e.firstErrorFor('name');
        _categoryError = e.firstErrorFor('category_id');
        _barcodeError = e.firstErrorFor('barcode');
        _sellPriceError = e.firstErrorFor('sell_price');
        _avgCostError = e.firstErrorFor('avg_cost');
        _minStockError = e.firstErrorFor('min_stock');
        _unitError = e.firstErrorFor('unit');
        if (e.fieldErrors.isEmpty) {
          _generalError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(() => _generalError = e.message);
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(
        () => _generalError = 'Terjadi kesalahan sistem. Silakan coba kembali.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hapus Produk',
      message:
          'Apakah Anda yakin ingin menghapus produk "${widget.product!.name}"?',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await ref
            .read(productControllerProvider.notifier)
            .deleteProduct(widget.product!.id);
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _generalError = 'Gagal menghapus produk: $e';
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final suppliers = ref.watch(suppliersProvider);

    return AppScaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Produk' : 'Tambah Produk Baru'),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              tooltip: 'Hapus Produk',
              onPressed: _isLoading ? null : _handleDelete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_generalError != null) ...[
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _generalError!,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // Bagian Foto Produk
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusCard,
                      ),
                      border: Border.all(color: AppColors.outline, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildImagePreview(),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: InkWell(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.field, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: AppColors.field,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if ((_pickedImageBytes != null ||
                (widget.product?.imageUrl != null &&
                    !_removeExistingImage))) ...[
              const SizedBox(height: AppSpacing.xs),
              Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _pickedImageBytes = null;
                      _pickedImageFilename = null;
                      _removeExistingImage = true;
                    });
                  },
                  child: const Text(
                    'Hapus Foto',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),

            // Nama & Barcode
            KTextField(
              controller: _nameController,
              label: 'Nama Produk *',
              hint: 'contoh: Susu UHT Cokelat 200ml',
              errorText: _nameError,
            ),
            const SizedBox(height: AppSpacing.md),

            KTextField(
              controller: _barcodeController,
              label: 'Barcode (Opsional)',
              hint: '899123456789',
              errorText: _barcodeError,
            ),
            const SizedBox(height: AppSpacing.md),

            // Kategori Dropdown
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kategori *', style: AppTextStyles.bodyBold),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<int>(
                  initialValue:
                      categories.any((c) => c.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : null,
                  hint: const Text('Pilih Kategori'),
                  decoration: InputDecoration(errorText: _categoryError),
                  items: categories.map((c) {
                    return DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(c.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedCategoryId = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Supplier Dropdown
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Supplier (Opsional)',
                  style: AppTextStyles.bodyBold,
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<int?>(
                  initialValue:
                      (_selectedSupplierId == null ||
                          suppliers.any((s) => s.id == _selectedSupplierId))
                      ? _selectedSupplierId
                      : null,
                  hint: const Text('Pilih Supplier (Tanpa Supplier)'),
                  decoration: const InputDecoration(),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tanpa Supplier'),
                    ),
                    ...suppliers.map((s) {
                      return DropdownMenuItem<int?>(
                        value: s.id,
                        child: Text(s.name),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedSupplierId = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Harga Jual & Harga Modal
            Row(
              children: [
                Expanded(
                  child: KTextField(
                    controller: _sellPriceController,
                    label: 'Harga Jual *',
                    hint: '0',
                    isRupiah: true,
                    errorText: _sellPriceError,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: KTextField(
                    controller: _avgCostController,
                    label: 'Harga Modal',
                    hint: '0',
                    isRupiah: true,
                    errorText: _avgCostError,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Satuan & Stok Minimum
            Row(
              children: [
                Expanded(
                  child: KTextField(
                    controller: _unitController,
                    label: 'Satuan',
                    hint: 'pcs',
                    errorText: _unitError,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: KTextField(
                    controller: _minStockController,
                    label: 'Stok Minimum',
                    hint: '5',
                    keyboardType: TextInputType.number,
                    errorText: _minStockError,
                  ),
                ),
              ],
            ),

            if (isEdit) ...[
              const SizedBox(height: AppSpacing.md),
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
                    Expanded(
                      child: Text(
                        'Stok saat ini: ${widget.product!.stockQty} ${widget.product!.unit}. Stok diatur via faktur pembelian atau stok opname.',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.xxl),

            // Tombol Simpan
            KButton(
              text: isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
              variant: KButtonVariant.primary,
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    if (_pickedImageBytes != null) {
      return Image.memory(_pickedImageBytes!, fit: BoxFit.cover);
    }

    if (widget.product?.imageUrl != null &&
        widget.product!.imageUrl!.isNotEmpty &&
        !_removeExistingImage) {
      return ProductImage(
        imageUrl: widget.product!.imageUrl,
        fit: BoxFit.cover,
        iconSize: 40,
      );
    }

    return const Icon(
      Icons.add_photo_alternate_outlined,
      color: AppColors.textMuted,
      size: 40,
    );
  }
}
