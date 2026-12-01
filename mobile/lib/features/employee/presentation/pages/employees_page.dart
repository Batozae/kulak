import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/employee_controller.dart';
import '../widgets/cashier_form_sheet.dart';
import '../widgets/owner_attendance_tab.dart';
import '../widgets/owner_commissions_tab.dart';
import '../widgets/temp_pin_dialog.dart';
import 'cashier_detail_page.dart';

/// Halaman daftar Pegawai, Absensi, dan Upah & Komisi khusus Pemilik (/employees).
class EmployeesPage extends ConsumerStatefulWidget {
  const EmployeesPage({super.key});

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends ConsumerState<EmployeesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Pegawai'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.secondary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Kasir'),
            Tab(text: 'Absensi'),
            Tab(text: 'Upah & Komisi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _CashiersTab(),
          OwnerAttendanceTab(),
          OwnerCommissionsTab(),
        ],
      ),
    );
  }
}

class _CashiersTab extends ConsumerWidget {
  const _CashiersTab();

  Future<void> _addCashier(BuildContext context, WidgetRef ref) async {
    final res = await CashierFormSheet.show(context);
    if (res == null || !res.saved || !context.mounted) return;

    if (res.tempPin != null && res.tempPin!.isNotEmpty) {
      await TempPinDialog.show(context, tempPin: res.tempPin!);
      ref.read(employeeListControllerProvider.notifier).clearTempPin();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employeesAsync = ref.watch(employeeListControllerProvider);

    return Column(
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
                text: 'Tambah kasir',
                icon: Icons.person_add_outlined,
                variant: KButtonVariant.primary,
                fullWidth: false,
                onPressed: () => _addCashier(context, ref),
              ),
            ),
          ),
          Expanded(
            child: employeesAsync.when(
              loading: () =>
                  const StateView.loading(message: 'Memuat daftar kasir...'),
              error: (err, _) => StateView.error(
                message: err is ApiException
                    ? err.message
                    : 'Gagal memuat daftar kasir.',
                onRetry: () =>
                    ref.read(employeeListControllerProvider.notifier).refresh(),
              ),
              data: (data) {
                if (data.cashiers.isEmpty) {
                  return StateView.empty(
                    icon: Icons.people_outline,
                    message: 'Belum ada kasir terdaftar.',
                    action: KButton(
                      text: 'Muat Ulang',
                      variant: KButtonVariant.secondary,
                      fullWidth: false,
                      onPressed: () => ref
                          .read(employeeListControllerProvider.notifier)
                          .refresh(),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(employeeListControllerProvider.notifier)
                      .refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: data.cashiers.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final cashier = data.cashiers[index];
                      return KCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CashierDetailPage(cashierId: cashier.id),
                          ),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.secondaryTint,
                              child: Icon(
                                Icons.person_outline,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cashier.name,
                                    style: AppTextStyles.bodyBold,
                                  ),
                                  Text(
                                    '@${cashier.username}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            cashier.isActive
                                ? KBadge.success('Aktif')
                                : KBadge.danger('Nonaktif'),
                            const SizedBox(width: AppSpacing.xs),
                            const Icon(
                              Icons.chevron_right,
                              color: AppColors.textMuted,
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
      );
  }
}
