import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controllers/notification_polling_controller.dart';

/// Ikon lonceng notifikasi di AppBar kedua shell dengan badge angka (99+ bila > 99).
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      notificationPollingProvider.select((s) => s.unreadCount),
    );
    final label = count > 99 ? '99+' : '$count';

    return IconButton(
      tooltip: 'Notifikasi',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.danger,
        textColor: AppColors.field,
        label: Text(
          label,
          style: AppTextStyles.captionBold.copyWith(
            color: AppColors.field,
            fontSize: 10,
          ),
        ),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Pembungkus di kedua shell untuk mengaktifkan polling tunggal dan menampilkan SnackBar notifikasi baru.
class NotificationPollingScope extends ConsumerWidget {
  const NotificationPollingScope({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Memastikan provider polling tetap aktif selama shell terpasang.
    ref.watch(notificationPollingProvider);

    ref.listen<int>(
      notificationPollingProvider.select((s) => s.newNotificationEventSeq),
      (prev, next) {
        if (prev != null && next > prev && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Ada notifikasi baru'),
              action: SnackBarAction(
                label: 'Lihat',
                onPressed: () => context.push('/notifications'),
              ),
            ),
          );
        }
      },
    );

    return child;
  }
}
