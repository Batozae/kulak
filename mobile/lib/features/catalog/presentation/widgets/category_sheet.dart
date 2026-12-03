import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../controllers/category_controller.dart';
import '../../data/models/category_model.dart';

/// Form Bottom Sheet untuk Tambah / Edit Kategori (Dokumen 05 Bagian 5).
class CategorySheet extends ConsumerStatefulWidget {
  const CategorySheet({super.key, this.category});

  final CategoryModel? category;

  static Future<void> show(BuildContext context, {CategoryModel? category}) {
    return KBottomSheet.show(
      context: context,
      title: category == null ? 'Tambah Kategori' : 'Edit Kategori',
      child: CategorySheet(category: category),
    );
  }

  @override
  ConsumerState<CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<CategorySheet> {
  late final TextEditingController _nameController;
  String? _nameError;
  String? _generalError;
  bool _isLoading = false;

  bool get isEdit => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    setState(() {
      _nameError = null;
      _generalError = null;
    });

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Nama kategori wajib diisi.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (isEdit) {
        await ref
            .read(categoryControllerProvider.notifier)
            .updateCategory(widget.category!.id, name);
      } else {
        await ref
            .read(categoryControllerProvider.notifier)
            .createCategory(name);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ValidationException catch (e) {
      setState(() {
        _nameError = e.firstErrorFor('name');
        if (_nameError == null) {
          _generalError = e.message;
        }
      });
    } on ConflictException catch (e) {
      setState(
        () => _generalError = e.message.isNotEmpty
            ? e.message
            : 'Kategori tidak dapat diproses karena konflik data.',
      );
    } on ApiException catch (e) {
      setState(() => _generalError = e.message);
    } catch (_) {
      setState(
        () => _generalError = 'Terjadi kesalahan. Silakan coba kembali.',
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
      title: 'Hapus Kategori',
      message:
          'Apakah Anda yakin ingin menghapus kategori "${widget.category!.name}"? Kategori yang memiliki produk tidak dapat dihapus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline,
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await ref
            .read(categoryControllerProvider.notifier)
            .deleteCategory(widget.category!.id);
        if (mounted) Navigator.of(context).pop();
      } on ConflictException catch (e) {
        setState(() {
          _isLoading = false;
          _generalError = e.message.isNotEmpty ? e.message : 'Kategori tidak dapat dihapus karena masih digunakan oleh produk.';
        });
      } catch (e) {
        setState(() {
          _isLoading = false;
          _generalError = e is ApiException
              ? e.message
              : 'Gagal menghapus kategori.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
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
                    style: AppTextStyles.body.copyWith(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        KTextField(
          controller: _nameController,
          label: 'Nama Kategori',
          hint: 'contoh: Minuman, Makanan Ringan',
          errorText: _nameError,
          autofocus: true,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.xl),
        KButton(
          text: isEdit ? 'Simpan Perubahan' : 'Tambah Kategori',
          variant: KButtonVariant.primary,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
        if (isEdit) ...[
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.danger,
              size: 18,
            ),
            label: const Text(
              'Hapus Kategori',
              style: TextStyle(color: AppColors.danger),
            ),
            onPressed: _isLoading ? null : _handleDelete,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
