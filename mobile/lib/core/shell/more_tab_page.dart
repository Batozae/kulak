import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/approval/presentation/controllers/approval_controller.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/notification/presentation/controllers/notification_polling_controller.dart';
import '../../features/notification/presentation/widgets/notification_bell_button.dart';
import '../session/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/k_badge.dart';
import '../widgets/k_button.dart';
import '../widgets/k_card.dart';

/// Halaman tab "Lainnya" sementara untuk Pemilik dan Kasir.
/// Memuat informasi pengguna aktif dan tombol keluar (logout).
class MoreTabPage extends ConsumerWidget {
  const MoreTabPage({
    super.key,
    this.title = 'Lainnya',
  });

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;
    final unreadNotifications = ref.watch(
      notificationPollingProvider.select((s) => s.unreadCount),
    );
    final pendingApprovals = session?.isOwner == true
        ? ref.watch(
            approvalListControllerProvider.select(
              (s) => s.value?.pendingCount ?? 0,
            ),
          )
        : 0;

    return AppScaffold(
      appBar: AppBar(
        title: Text(title),
        actions: const [NotificationBellButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.secondary,
                        child: Icon(Icons.person, color: AppColors.field),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session?.userName ?? 'Pengguna Kulak',
                              style: AppTextStyles.sectionTitle,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Peran: ${session?.isOwner == true ? "Pemilik Usaha" : "Kasir"}',
                              style: AppTextStyles.caption,
                            ),
                            if (session?.businessName != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                session!.businessName!,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Text(
              'Pengaturan & Fitur Usaha',
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Profil Saya (semua peran)
            KCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onTap: () => context.push('/profile'),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.secondaryTint,
                    child: Icon(
                      Icons.manage_accounts_outlined,
                      color: AppColors.secondary,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Profil', style: AppTextStyles.bodyBold),
                        Text(
                          'Lihat informasi akun dan ubah nama pengguna',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Notifikasi (semua peran)
            KCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onTap: () => context.push('/notifications'),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.secondaryTint,
                    child: Icon(
                      Icons.notifications_outlined,
                      color: AppColors.secondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Notifikasi', style: AppTextStyles.bodyBold),
                        Text(
                          'Lihat pemberitahuan stok, persetujuan, dan shift',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  if (unreadNotifications > 0) ...[
                    KBadge(
                      text: unreadNotifications > 99
                          ? '99+'
                          : '$unreadNotifications',
                      variant: KBadgeVariant.danger,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            if (session?.isCashier == true) ...[
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/attendance'),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.fingerprint_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Absensi', style: AppTextStyles.bodyBold),
                          Text(
                            'Catat jam masuk, pulang, dan lihat riwayat absensi',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            if (session?.isOwner == true) ...[
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/promos'),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.local_offer_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Promo', style: AppTextStyles.bodyBold),
                          Text(
                            'Kelola promo diskon produk dan transaksi',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/customers'),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.people_outline,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pelanggan', style: AppTextStyles.bodyBold),
                          Text(
                            'Daftar pelanggan dan laporan belanja pelanggan',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/employees'),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.badge_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pegawai', style: AppTextStyles.bodyBold),
                          Text(
                            'Kelola akun kasir, reset PIN, dan tarif upah',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/business-profile'),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.storefront_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Profil Usaha', style: AppTextStyles.bodyBold),
                          Text(
                            'Ubah nama, alamat, dan nomor telepon usaha',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/shifts'),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.schedule_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pengawasan & Riwayat Shift',
                            style: AppTextStyles.bodyBold,
                          ),
                          Text(
                            'Pantau shift kasir aktif, riwayat penutupan, dan rekonsiliasi kas',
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
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/sales-history'),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat Transaksi',
                            style: AppTextStyles.bodyBold,
                          ),
                          Text(
                            'Lihat seluruh transaksi penjualan, diskon, dan modal usaha',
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
              ),
              const SizedBox(height: AppSpacing.md),
              KCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: () => context.push('/approvals'),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryTint,
                      child: Icon(
                        Icons.fact_check_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Persetujuan Void & Refund',
                            style: AppTextStyles.bodyBold,
                          ),
                          Text(
                            'Setujui atau tolak pengajuan retur dan pembatalan dari kasir',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    if (pendingApprovals > 0) ...[
                      KBadge(
                        text: '$pendingApprovals',
                        variant: KBadgeVariant.secondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            KCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Fitur manajemen profil, staf, dan pengaturan toko akan tersedia pada fase modul berikutnya.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  KButton(
                    text: 'Keluar dari Akun',
                    variant: KButtonVariant.danger,
                    icon: Icons.logout,
                    isLoading: isLoading,
                    onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
