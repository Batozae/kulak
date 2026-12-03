import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/promo_model.dart';
import '../controllers/product_controller.dart';
import '../controllers/promo_controller.dart';
import '../widgets/promo_form_sheet.dart';

/// Halaman daftar Promo khusus Pemilik (/promos).
class PromosPage extends ConsumerWidget {
  const PromosPage({super.key});

  String? _resolveProductName(WidgetRef ref, int? productId) {
    if (productId == null) return null;
    final products = ref.watch(productControllerProvider).value?.products;
    if (products == null) return null;
    for (final p in products) {
      if (p.id == productId) return p.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promosAsync = ref.watch(promoControllerProvider);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(title: const Text('Promo')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              child: KButton(
                text: 'Tambah promo',
                icon: Icons.add,
                variant: KButtonVariant.primary,
                fullWidth: false,
                onPressed: () => PromoFormSheet.show(context),
              ),
            ),
          ),
          Expanded(
            child: promosAsync.when(
              loading: () =>
                  const StateView.loading(message: 'Memuat daftar promo...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat daftar promo.',
                onRetry: () =>
                    ref.read(promoControllerProvider.notifier).refresh(),
              ),
              data: (promos) {
                if (promos.isEmpty) {
                  return StateView.empty(
                    icon: Icons.local_offer_outlined,
                    message: 'Belum ada promo terdaftar.',
                    action: KButton(
                      text: 'Muat Ulang',
                      variant: KButtonVariant.secondary,
                      fullWidth: false,
                      onPressed: () =>
                          ref.read(promoControllerProvider.notifier).refresh(),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(promoControllerProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: promos.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final promo = promos[index];
                      final productName = _resolveProductName(
                        ref,
                        promo.productId,
                      );
                      return _PromoTile(
                        promo: promo,
                        productName: productName,
                        onTap: () => PromoFormSheet.show(
                          context,
                          promo: promo,
                          initialProductName: productName,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoTile extends StatelessWidget {
  final PromoModel promo;
  final String? productName;
  final VoidCallback onTap;

  const _PromoTile({
    required this.promo,
    required this.productName,
    required this.onTap,
  });

  String _formatPeriod() {
    final start = promo.startsAt != null
        ? formatDate(promo.startsAt!.toLocal())
        : null;
    final end = promo.endsAt != null
        ? formatDate(promo.endsAt!.toLocal())
        : null;
    if (start != null && end != null) return '$start - $end';
    if (start != null) return 'Mulai $start';
    if (end != null) return 'Sampai $end';
    return 'Tanpa batas waktu';
  }

  @override
  Widget build(BuildContext context) {
    final valueLabel = promo.isPercent
        ? 'Diskon ${promo.value}%'
        : 'Diskon ${formatRupiah(promo.value)}';
    final scopeLabel = promo.isProductScope ? 'Produk' : 'Transaksi';

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(promo.name, style: AppTextStyles.bodyBold),
              ),
              promo.isActive
                  ? KBadge.success('Aktif')
                  : KBadge.danger('Nonaktif'),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$valueLabel • Cakupan: $scopeLabel',
            style: AppTextStyles.body.copyWith(color: AppColors.secondary),
          ),
          if (promo.isProductScope && promo.productId != null) ...[
            const SizedBox(height: 2),
            Text(
              'Produk: ${productName ?? '#${promo.productId}'}',
              style: AppTextStyles.caption,
            ),
          ],
          if (promo.minPurchase != null && promo.minPurchase! > 0) ...[
            const SizedBox(height: 2),
            Text(
              'Min. belanja: ${formatRupiah(promo.minPurchase!)}',
              style: AppTextStyles.caption,
            ),
          ],
          const SizedBox(height: 2),
          Text(
            'Periode: ${_formatPeriod()}',
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
