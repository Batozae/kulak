import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/product_model.dart';
import '../../data/models/promo_model.dart';
import '../controllers/product_search_provider.dart';
import '../controllers/promo_controller.dart';

/// Sheet form tambah/ubah promo (Pemilik).
class PromoFormSheet extends ConsumerStatefulWidget {
  final PromoModel? promo;
  final String? initialProductName;

  const PromoFormSheet({super.key, this.promo, this.initialProductName});

  static Future<bool?> show(
    BuildContext context, {
    PromoModel? promo,
    String? initialProductName,
  }) {
    return KBottomSheet.show<bool>(
      context: context,
      title: promo == null ? 'Tambah promo' : 'Ubah promo',
      child: PromoFormSheet(
        promo: promo,
        initialProductName: initialProductName,
      ),
    );
  }

  @override
  ConsumerState<PromoFormSheet> createState() => _PromoFormSheetState();
}

class _PromoFormSheetState extends ConsumerState<PromoFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _valueController;
  late final TextEditingController _minPurchaseController;

  late String _type;
  late String _scope;
  int? _productId;
  String? _productName;
  DateTime? _startsAt;
  DateTime? _endsAt;
  late bool _isActive;
  bool _isDeactivating = false;

  @override
  void initState() {
    super.initState();
    final p = widget.promo;
    _nameController = TextEditingController(text: p?.name ?? '');
    _type = p?.type ?? 'percent';
    _scope = p?.scope ?? 'transaction';
    _valueController = TextEditingController(
      text: p != null
          ? (p.isPercent ? '${p.value}' : formatRupiahInput(p.value))
          : '',
    );
    _minPurchaseController = TextEditingController(
      text: p?.minPurchase != null ? formatRupiahInput(p!.minPurchase!) : '',
    );
    _productId = p?.productId;
    _productName = widget.initialProductName;
    _startsAt = p?.startsAt?.toLocal();
    _endsAt = p?.endsAt?.toLocal();
    _isActive = p?.isActive ?? true;

    Future.microtask(() {
      if (mounted) {
        ref.read(promoFormControllerProvider.notifier).reset();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    _minPurchaseController.dispose();
    super.dispose();
  }

  Future<void> _pickProduct() async {
    final picked = await KBottomSheet.show<ProductModel>(
      context: context,
      title: 'Pilih produk',
      child: const _PromoProductPicker(),
    );
    if (picked != null && mounted) {
      setState(() {
        _productId = picked.id;
        _productName = picked.name;
      });
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startsAt ?? DateTime.now())
        : (_endsAt ?? _startsAt ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart) {
          _startsAt = picked;
        } else {
          _endsAt = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final value = _type == 'nominal'
        ? (parseRupiahInput(_valueController.text) ?? 0)
        : (int.tryParse(_valueController.text.trim()) ?? 0);
    final minPurchase = parseRupiahInput(_minPurchaseController.text);

    final ok = await ref
        .read(promoFormControllerProvider.notifier)
        .submit(
          id: widget.promo?.id,
          name: _nameController.text,
          type: _type,
          scope: _scope,
          productId: _scope == 'product' ? _productId : null,
          value: value,
          minPurchase: minPurchase,
          startsAt: _startsAt,
          endsAt: _endsAt,
          isActive: _isActive,
        );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _deactivate() async {
    final promo = widget.promo;
    if (promo == null) return;

    final confirm = await KConfirmDialog.show(
      context: context,
      title: 'Nonaktifkan promo?',
      message:
          'Promo "${promo.name}" akan dinonaktifkan dan tidak berlaku lagi pada transaksi baru.',
      confirmLabel: 'Nonaktifkan',
      isDestructive: true,
    );
    if (confirm != true || !mounted) return;

    setState(() => _isDeactivating = true);
    try {
      await ref
          .read(promoControllerProvider.notifier)
          .deactivatePromo(promo.id);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Gagal menonaktifkan promo.';
      showAppSnack(context, msg);
    } finally {
      if (mounted) setState(() => _isDeactivating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(promoFormControllerProvider);
    final errors = formState.fieldErrors;
    final busy = formState.isSubmitting || _isDeactivating;

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.secondaryTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Satu promo terbaik per cakupan; promo produk dan transaksi bisa bertumpuk. Harga akhir dihitung server.',
              style: AppTextStyles.caption.copyWith(color: AppColors.secondary),
            ),
          ),
          if (formState.generalError != null &&
              formState.fieldErrors.isEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              formState.generalError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Nama promo',
              errorText: errors['name'],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Tipe diskon', style: AppTextStyles.captionBold),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('Persen (%)'),
                labelStyle: TextStyle(
                  color: _type == 'percent' ? Colors.white : null,
                ),
                selected: _type == 'percent',
                onSelected: busy
                    ? null
                    : (_) => setState(() {
                        _type = 'percent';
                        final parsed = parseRupiahInput(_valueController.text);
                        _valueController.text =
                            parsed != null ? '$parsed' : '';
                      }),
              ),
              ChoiceChip(
                label: const Text('Nominal (Rp)'),
                labelStyle: TextStyle(
                  color: _type == 'nominal' ? Colors.white : null,
                ),
                selected: _type == 'nominal',
                onSelected: busy
                    ? null
                    : (_) => setState(() {
                        _type = 'nominal';
                        final parsed = parseRupiahInput(_valueController.text);
                        _valueController.text = parsed != null
                            ? formatRupiahInput(parsed)
                            : '';
                      }),
              ),
            ],
          ),
          if (errors['type'] != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                errors['type']!,
                style: AppTextStyles.caption.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          const Text('Cakupan promo', style: AppTextStyles.captionBold),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('Transaksi'),
                labelStyle: TextStyle(
                  color: _scope == 'transaction' ? Colors.white : null,
                ),
                selected: _scope == 'transaction',
                onSelected: busy
                    ? null
                    : (_) => setState(() => _scope = 'transaction'),
              ),
              ChoiceChip(
                label: const Text('Produk'),
                labelStyle: TextStyle(
                  color: _scope == 'product' ? Colors.white : null,
                ),
                selected: _scope == 'product',
                onSelected: busy
                    ? null
                    : (_) => setState(() => _scope = 'product'),
              ),
            ],
          ),
          if (errors['scope'] != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                errors['scope']!,
                style: AppTextStyles.caption.copyWith(color: AppColors.danger),
              ),
            ),
          if (_scope == 'product') ...[
            const SizedBox(height: AppSpacing.md),
            KCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onTap: busy ? null : _pickProduct,
              child: Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Produk', style: AppTextStyles.caption),
                        Text(
                          _productId == null
                              ? 'Pilih produk dari katalog'
                              : (_productName ?? 'Produk #$_productId'),
                          style: AppTextStyles.bodyBold,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
            if (errors['product_id'] != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  errors['product_id']!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _valueController,
            label: _type == 'percent' ? 'Nilai (%)' : 'Nilai (Rp)',
            hint: _type == 'percent'
                ? 'Masukkan angka 1 sampai 100'
                : 'Nominal potongan dalam rupiah',
            isRupiah: _type == 'nominal',
            keyboardType: TextInputType.number,
            inputFormatters: _type == 'percent'
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
            errorText: errors['value'],
          ),
          const SizedBox(height: AppSpacing.md),
          KTextField(
            controller: _minPurchaseController,
            label: 'Minimum belanja (opsional)',
            isRupiah: true,
            errorText: errors['min_purchase'],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _DateFieldBox(
                  label: 'Mulai (opsional)',
                  value: _startsAt != null ? formatDate(_startsAt!) : null,
                  errorText: errors['starts_at'],
                  onTap: busy ? null : () => _pickDate(isStart: true),
                  onClear: busy || _startsAt == null
                      ? null
                      : () => setState(() => _startsAt = null),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _DateFieldBox(
                  label: 'Berakhir (opsional)',
                  value: _endsAt != null ? formatDate(_endsAt!) : null,
                  errorText: errors['ends_at'],
                  onTap: busy ? null : () => _pickDate(isStart: false),
                  onClear: busy || _endsAt == null
                      ? null
                      : () => setState(() => _endsAt = null),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Promo aktif', style: AppTextStyles.bodyBold),
              value: _isActive,
              onChanged: busy ? null : (val) => setState(() => _isActive = val),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          KButton(
            text: 'Simpan',
            variant: KButtonVariant.primary,
            isLoading: formState.isSubmitting,
            onPressed: busy ? null : _submit,
          ),
          if (widget.promo != null && widget.promo!.isActive) ...[
            const SizedBox(height: AppSpacing.sm),
            KButton(
              text: 'Nonaktifkan promo',
              variant: KButtonVariant.danger,
              icon: Icons.block_outlined,
              isLoading: _isDeactivating,
              onPressed: busy ? null : _deactivate,
            ),
          ],
        ],
      ),
    );
  }
}

class _DateFieldBox extends StatelessWidget {
  final String label;
  final String? value;
  final String? errorText;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const _DateFieldBox({
    required this.label,
    required this.value,
    this.errorText,
    this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          onTap: onTap,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.caption),
                    Text(
                      value ?? 'Pilih tanggal',
                      style: AppTextStyles.body.copyWith(
                        color: value == null
                            ? AppColors.textMuted
                            : AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (onClear != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onClear,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              errorText!,
              style: AppTextStyles.caption.copyWith(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

class _PromoProductPicker extends ConsumerStatefulWidget {
  const _PromoProductPicker();

  @override
  ConsumerState<_PromoProductPicker> createState() =>
      _PromoProductPickerState();
}

class _PromoProductPickerState extends ConsumerState<_PromoProductPicker> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        setState(() => _debouncedQuery = val.trim());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = ref.watch(productSearchProvider(_debouncedQuery));

    return SizedBox(
      height: 400,
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: _onChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama atau SKU produk...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: searchAsync.when(
              loading: () =>
                  const StateView.loading(message: 'Mencari produk...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat produk.',
                onRetry: () =>
                    ref.invalidate(productSearchProvider(_debouncedQuery)),
              ),
              data: (products) {
                if (products.isEmpty) {
                  return const StateView.empty(
                    message: 'Produk tidak ditemukan.',
                    icon: Icons.inventory_2_outlined,
                  );
                }
                return ListView.separated(
                  itemCount: products.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return KCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      onTap: () => Navigator.of(context).pop(product),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: AppTextStyles.bodyBold,
                                ),
                                Text(
                                  formatRupiah(product.sellPrice),
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.textMuted,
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
      ),
    );
  }
}
