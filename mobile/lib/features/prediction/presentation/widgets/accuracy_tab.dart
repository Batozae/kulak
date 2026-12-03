import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/prediction_controller.dart';

/// Sub-tab Akurasi model terpilih per produk (MAE & WAPE).
class AccuracyTab extends ConsumerWidget {
  const AccuracyTab({super.key});

  String _confidenceLabel(String? c) {
    switch (c) {
      case 'high':
        return 'Tinggi';
      case 'medium':
        return 'Sedang';
      case 'low':
        return 'Rendah';
      default:
        return '-';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accuracyAsync = ref.watch(predictionAccuracyProvider);

    return accuracyAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat akurasi model...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat akurasi model.',
        onRetry: () => ref.invalidate(predictionAccuracyProvider),
      ),
      data: (summary) {
        if (summary.items.isEmpty) {
          return const StateView.empty(
            icon: Icons.analytics_outlined,
            message: 'Belum ada data evaluasi akurasi model.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(predictionAccuracyProvider),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (summary.avgWape != null) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rata-rata WAPE Bisnis',
                        style: AppTextStyles.sectionTitle,
                      ),
                      Text(
                        '${(summary.avgWape! * 100).toStringAsFixed(1)}%',
                        style: AppTextStyles.totalAmount.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              for (final item in summary.items) ...[
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  onTap: item.productId != null
                      ? () => context.push('/prediction/${item.productId}')
                      : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: AppTextStyles.bodyBold,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Model terpilih: ${item.model}',
                              style: AppTextStyles.caption,
                            ),
                            if (item.confidence != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              KBadge(
                                text:
                                    'Keyakinan: ${_confidenceLabel(item.confidence)}',
                                variant: KBadgeVariant.neutral,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'MAE: ${item.mae?.toStringAsFixed(2) ?? '-'}',
                            style: AppTextStyles.bodyBold,
                          ),
                          Text(
                            'WAPE: ${item.wape != null ? '${(item.wape! * 100).toStringAsFixed(1)}%' : '-'}',
                            style: AppTextStyles.captionBold.copyWith(
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        );
      },
    );
  }
}
