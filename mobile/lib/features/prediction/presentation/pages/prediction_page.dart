import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../controllers/prediction_controller.dart';
import '../widgets/accuracy_tab.dart';
import '../widgets/prediction_list_tab.dart';
import '../widgets/vs_actual_tab.dart';

/// Halaman utama Prediksi Pemilik dengan 4 sub-tab dan aksi Hitung ulang.
class PredictionPage extends ConsumerStatefulWidget {
  const PredictionPage({super.key});

  @override
  ConsumerState<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends ConsumerState<PredictionPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleRecompute() async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Hitung Ulang Prediksi?',
      message:
          'Sistem akan menghitung ulang model dan saran belanja untuk seluruh produk aktif bisnis Anda.',
      confirmLabel: 'Hitung Ulang',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;

    try {
      final count = await ref
          .read(predictionActionControllerProvider.notifier)
          .recompute();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Prediksi $count produk berhasil diperbarui.')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghitung ulang prediksi.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActionLoading = ref.watch(
      predictionActionControllerProvider.select((s) => s.isLoading),
    );

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Prediksi'),
        actions: [
          const NotificationBellButton(),
          PopupMenuButton<String>(
            enabled: !isActionLoading,
            onSelected: (value) {
              if (value == 'recompute') _handleRecompute();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'recompute',
                child: Row(
                  children: [
                    Icon(Icons.refresh, size: 18),
                    SizedBox(width: 8),
                    Text('Hitung ulang'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Perlu Belanja'),
            Tab(text: 'Semua'),
            Tab(text: 'Prediksi vs Realisasi'),
            Tab(text: 'Akurasi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          PredictionListTab(needsRestockOnly: true),
          PredictionListTab(needsRestockOnly: false),
          VsActualTab(),
          AccuracyTab(),
        ],
      ),
    );
  }
}
