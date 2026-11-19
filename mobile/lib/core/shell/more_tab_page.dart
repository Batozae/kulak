import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../session/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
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

    return AppScaffold(
      appBar: AppBar(
        title: Text(title),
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
              'Pengaturan & Akun',
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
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
