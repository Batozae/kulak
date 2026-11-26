import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_bottom_sheet.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_text_field.dart';
import '../../../transaction/domain/entities/sale.dart';
import '../controllers/approval_controller.dart';
import '../../domain/entities/approval_request.dart';

/// Bottom sheet pengajuan void/refund oleh Kasir pada transaksi completed.
class ReturnRequestSheet extends ConsumerStatefulWidget {
  const ReturnRequestSheet({
    super.key,
    required this.sale,
  });

  final Sale sale;

  static Future<ApprovalRequest?> show(
    BuildContext context, {
    required Sale sale,
  }) {
    return KBottomSheet.show<ApprovalRequest>(
      context: context,
      title: 'Ajukan Void / Refund',
      blur: false,
      child: ReturnRequestSheet(sale: sale),
    );
  }

  @override
  ConsumerState<ReturnRequestSheet> createState() => _ReturnRequestSheetState();
}

class _ReturnRequestSheetState extends ConsumerState<ReturnRequestSheet> {
  late String _type;
  final _reasonController = TextEditingController();
  final Map<int, int> _refundQtyByItemId = {};

  bool _isSubmitting = false;
  String? _reasonError;
  String? _itemsError;
  String? _generalError;

  bool get _canVoid => widget.sale.returns.isEmpty;

  @override
  void initState() {
    super.initState();
    _type = _canVoid ? 'void' : 'refund';
    for (final item in widget.sale.items) {
      _refundQtyByItemId[item.id] = 0;
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final reason = _reasonController.text.trim();
    final selectedItems = _refundQtyByItemId.entries
        .where((e) => e.value > 0)
        .map((e) => (saleItemId: e.key, qty: e.value))
        .toList();

    setState(() {
      _reasonError = reason.isEmpty ? 'Alasan pengajuan wajib diisi.' : null;
      _itemsError = (_type == 'refund' && selectedItems.isEmpty)
          ? 'Pilih minimal 1 item untuk direfund.'
          : null;
      _generalError = null;
    });

    if (_reasonError != null || _itemsError != null) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(returnRequestControllerProvider.notifier)
          .submit(
            saleId: widget.sale.id,
            type: _type,
            reason: reason,
            items: _type == 'refund' ? selectedItems : null,
          );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _reasonError = e.firstErrorFor('reason');
        _itemsError = e.firstErrorFor('items');
        if (_reasonError == null && _itemsError == null) {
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
        _generalError = 'Gagal mengirim pengajuan. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: SingleChildScrollView(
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

            const Text('Jenis Pengajuan', style: AppTextStyles.bodyBold),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                if (_canVoid) ...[
                  Expanded(
                    child: KButton(
                      text: 'Void Penuh',
                      variant: _type == 'void'
                          ? KButtonVariant.secondary
                          : KButtonVariant.text,
                      fullWidth: false,
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                                _type = 'void';
                                _itemsError = null;
                              }),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: KButton(
                    text: 'Refund Item',
                    variant: _type == 'refund'
                        ? KButtonVariant.secondary
                        : KButtonVariant.text,
                    fullWidth: false,
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() => _type = 'refund'),
                  ),
                ),
              ],
            ),

            if (!_canVoid) ...[
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Void penuh tidak tersedia karena transaksi sudah memiliki retur.',
                style: AppTextStyles.caption,
              ),
            ],

            const SizedBox(height: AppSpacing.md),
            KTextField(
              controller: _reasonController,
              label: 'Alasan (Wajib)',
              hint: 'Jelaskan alasan void/refund...',
              maxLines: 2,
              errorText: _reasonError,
              onChanged: (_) => setState(() => _reasonError = null),
            ),

            if (_type == 'refund') ...[
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Pilih Item & Jumlah Refund',
                style: AppTextStyles.bodyBold,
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
              const SizedBox(height: AppSpacing.xs),
              for (final item in widget.sale.items) ...[
                KCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.nameSnapshot,
                              style: AppTextStyles.bodyBold,
                            ),
                            Text(
                              'Dibeli: ${item.qty} x ${formatRupiah(item.price)}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: (_refundQtyByItemId[item.id] ?? 0) <= 0
                                ? null
                                : () => setState(() {
                                      _refundQtyByItemId[item.id] =
                                          (_refundQtyByItemId[item.id] ?? 0) - 1;
                                      _itemsError = null;
                                    }),
                          ),
                          Text(
                            '${_refundQtyByItemId[item.id] ?? 0}',
                            style: AppTextStyles.bodyBold,
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed:
                                (_refundQtyByItemId[item.id] ?? 0) >= item.qty
                                ? null
                                : () => setState(() {
                                      _refundQtyByItemId[item.id] =
                                          (_refundQtyByItemId[item.id] ?? 0) + 1;
                                      _itemsError = null;
                                    }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ],

            const SizedBox(height: AppSpacing.lg),
            KButton(
              text: 'Kirim Pengajuan',
              icon: Icons.send_outlined,
              variant: KButtonVariant.primary,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
