import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/notification_model.dart';
import '../controllers/notification_list_controller.dart';

/// Halaman daftar notifikasi untuk Pemilik dan Kasir (/notifications).
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  IconData _iconForType(String type) {
    switch (type) {
      case 'approval.requested':
        return Icons.fact_check_outlined;
      case 'approval.decided':
        return Icons.task_alt_outlined;
      case 'stock.low':
        return Icons.inventory_2_outlined;
      case 'cash.difference':
        return Icons.point_of_sale_outlined;
      case 'invoice.auto_draft':
        return Icons.description_outlined;
      case 'prediction.warning':
        return Icons.trending_up_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  Future<void> _onNotificationTap(
    BuildContext context,
    WidgetRef ref,
    NotificationModel item,
  ) async {
    try {
      await ref
          .read(notificationListControllerProvider.notifier)
          .markAsRead(item);
    } catch (_) {
      // Tetap lanjutkan navigasi bila markAsRead gagal sementara.
    }

    if (!context.mounted) return;

    switch (item.type) {
      case 'approval.requested':
        context.push('/approvals');
        break;
      case 'approval.decided':
        context.go('/orders');
        break;
      case 'stock.low':
        context.go('/inventory?tab=0');
        break;
      case 'cash.difference':
        final shiftId = item.shiftId;
        if (shiftId != null) {
          context.push('/shifts/$shiftId');
        } else {
          context.push('/shifts');
        }
        break;
      case 'invoice.auto_draft':
        context.go('/inventory?tab=3');
        break;
      case 'prediction.warning':
        context.go('/predictions');
        break;
      default:
        break;
    }
  }

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(notificationListControllerProvider.notifier)
          .markAllAsRead();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semua notifikasi ditandai sudah dibaca.'),
          ),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menandai notifikasi.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(notificationListControllerProvider);
    final unreadOnly = asyncState.value?.unreadOnly ?? false;
    final hasUnread = (asyncState.value?.items ?? []).any((n) => n.isUnread);

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            onPressed: hasUnread ? () => _markAllRead(context, ref) : null,
            child: const Text('Tandai semua dibaca'),
          ),
        ],
      ),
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
            child: Wrap(
              spacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: !unreadOnly,
                  selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: !unreadOnly
                        ? AppColors.secondary
                        : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.captionBold.copyWith(
                    color: !unreadOnly ? AppColors.secondary : AppColors.text,
                  ),
                  onSelected: (_) => ref
                      .read(notificationListControllerProvider.notifier)
                      .setUnreadOnly(false),
                ),
                ChoiceChip(
                  label: const Text('Belum dibaca'),
                  selected: unreadOnly,
                  selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: unreadOnly ? AppColors.secondary : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.captionBold.copyWith(
                    color: unreadOnly ? AppColors.secondary : AppColors.text,
                  ),
                  onSelected: (_) => ref
                      .read(notificationListControllerProvider.notifier)
                      .setUnreadOnly(true),
                ),
              ],
            ),
          ),

          Expanded(
            child: asyncState.when(
              loading: () =>
                  const StateView.loading(message: 'Memuat notifikasi...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat notifikasi.',
                onRetry: () => ref
                    .read(notificationListControllerProvider.notifier)
                    .refresh(),
              ),
              data: (data) {
                if (data.items.isEmpty) {
                  return StateView.empty(
                    icon: Icons.notifications_none_outlined,
                    message: unreadOnly
                        ? 'Tidak ada notifikasi yang belum dibaca.'
                        : 'Belum ada notifikasi.',
                    action: KButton(
                      text: 'Muat Ulang',
                      variant: KButtonVariant.secondary,
                      fullWidth: false,
                      onPressed: () => ref
                          .read(notificationListControllerProvider.notifier)
                          .refresh(),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(notificationListControllerProvider.notifier)
                      .refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: data.items.length + (data.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      if (index >= data.items.length) {
                        return Center(
                          child: KButton(
                            text: 'Muat Lagi',
                            variant: KButtonVariant.secondary,
                            fullWidth: false,
                            isLoading: data.isLoadingMore,
                            onPressed: () => ref
                                .read(
                                  notificationListControllerProvider.notifier,
                                )
                                .loadMore(),
                          ),
                        );
                      }

                      final item = data.items[index];
                      return KCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        onTap: () => _onNotificationTap(context, ref, item),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: item.isUnread
                                  ? AppColors.secondaryTint
                                  : AppColors.background,
                              child: Icon(
                                _iconForType(item.type),
                                size: 18,
                                color: item.isUnread
                                    ? AppColors.secondary
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (item.isUnread) ...[
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppColors.secondary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                      ],
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: item.isUnread
                                              ? AppTextStyles.bodyBold
                                              : AppTextStyles.body,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.body,
                                    style: AppTextStyles.caption,
                                  ),
                                  if (item.createdAt != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      formatRelativeTime(item.createdAt!),
                                      style: AppTextStyles.caption,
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
              },
            ),
          ),
        ],
      ),
    );
  }
}
