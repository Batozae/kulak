import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/stock_controller.dart';

/// Halaman detail hasil Stock Opname (GET /stock/opnames/{id}).
class OpnameDetailPage extends ConsumerWidget {
  const OpnameDetailPage({super.key, required this.opnameId});

  final int opnameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(stockOpnameDetailProvider(opnameId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Detail Stock Opname')),
      body: detailAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat detail opname...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat detail opname.',
          onRetry: () => ref.invalidate(stockOpnameDetailProvider(opnameId)),
        ),
        data: (opname) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Opname #${opname.id}',
                        style: AppTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (opname.createdAt != null)
                        Text(
                          formatDateTime(opname.createdAt!.toLocal()),
                          style: AppTextStyles.caption,
                        ),
                      if (opname.userName != null)
                        Text(
                          'Petugas: ${opname.userName}',
                          style: AppTextStyles.caption,
                        ),
                      if (opname.note != null && opname.note!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Catatan: ${opname.note}',
                          style: AppTextStyles.body,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text('Item Opname', style: AppTextStyles.sectionTitle),
                const SizedBox(height: AppSpacing.sm),
                KCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      for (var i = 0; i < opname.items.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: AppSpacing.md,
                            color: AppColors.outline,
                          ),
                        Builder(
                          builder: (_) {
                            final item = opname.items[i];
                            final diffText = item.diff > 0
                                ? '+${item.diff}'
                                : '${item.diff}';
                            final diffColor = item.diff == 0
                                ? AppColors.textMuted
                                : item.diff > 0
                                ? AppColors.success
                                : AppColors.danger;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.productName,
                                        style: AppTextStyles.bodyBold,
                                      ),
                                    ),
                                    Text(
                                      'Selisih: $diffText',
                                      style: AppTextStyles.bodyBold.copyWith(
                                        color: diffColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sistem: ${item.systemQty} │ Fisik: ${item.countedQty}',
                                  style: AppTextStyles.caption,
                                ),
                                if (item.reason != null &&
                                    item.reason!.isNotEmpty)
                                  Text(
                                    'Alasan: ${item.reason}',
                                    style: AppTextStyles.caption,
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
