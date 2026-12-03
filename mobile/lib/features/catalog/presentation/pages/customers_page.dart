import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../transaction/presentation/controllers/customer_controller.dart';
import '../widgets/customer_form_sheet.dart';
import '../widgets/customer_report_tab.dart';

/// Halaman Pelanggan (Daftar + Laporan) khusus Pemilik (/customers).
class CustomersPage extends ConsumerStatefulWidget {
  const CustomersPage({super.key});

  @override
  ConsumerState<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends ConsumerState<CustomersPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        title: const Text('Pelanggan'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.secondary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Daftar'),
            Tab(text: 'Laporan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _CustomerListTab(),
          CustomerReportTab(),
        ],
      ),
    );
  }
}

class _CustomerListTab extends ConsumerStatefulWidget {
  const _CustomerListTab();

  @override
  ConsumerState<_CustomerListTab> createState() => _CustomerListTabState();
}

class _CustomerListTabState extends ConsumerState<_CustomerListTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customerControllerProvider);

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
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau telepon...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              KButton(
                text: 'Tambah pelanggan',
                icon: Icons.person_add_outlined,
                variant: KButtonVariant.primary,
                fullWidth: false,
                onPressed: () => CustomerFormSheet.show(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: customersAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat daftar pelanggan...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat daftar pelanggan.',
              onRetry: () =>
                  ref.read(customerControllerProvider.notifier).refresh(),
            ),
            data: (customers) {
              final filtered = _query.isEmpty
                  ? customers
                  : customers
                        .where(
                          (c) =>
                              c.name.toLowerCase().contains(_query) ||
                              c.phone.toLowerCase().contains(_query),
                        )
                        .toList();

              if (filtered.isEmpty) {
                return StateView.empty(
                  icon: Icons.people_outline,
                  message: _query.isEmpty
                      ? 'Belum ada pelanggan terdaftar.'
                      : 'Pelanggan tidak ditemukan.',
                  action: KButton(
                    text: 'Muat Ulang',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () =>
                        ref.read(customerControllerProvider.notifier).refresh(),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(customerControllerProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    return KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () =>
                          CustomerFormSheet.show(context, customer: customer),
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
                                  customer.name,
                                  style: AppTextStyles.bodyBold,
                                ),
                                Text(
                                  customer.phone,
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.edit_outlined,
                            color: AppColors.textMuted,
                            size: 20,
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
