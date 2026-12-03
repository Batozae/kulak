import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/session/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/k_confirm_dialog.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../../domain/entities/sale.dart';
import '../controllers/sales_history_controller.dart';
import '../widgets/payment_sheet.dart';
import '../widgets/payment_success_dialog.dart';
import '../widgets/sale_detail_sheet.dart';

/// Halaman Riwayat Transaksi untuk Kasir (2 segmen: Transaksi Saya & Tertunda)
/// dan Pemilik (semua transaksi bisnis).
class SalesHistoryPage extends ConsumerStatefulWidget {
  const SalesHistoryPage({super.key});

  @override
  ConsumerState<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends ConsumerState<SalesHistoryPage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    final isOwner = ref.read(sessionProvider)?.isOwner == true;
    if (!isOwner) {
      _tabController = TabController(length: 2, vsync: this);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(sessionProvider)?.isOwner == true;

    if (isOwner) {
      return AppScaffold(
        centerContent: false,
        appBar: AppBar(
          title: const Text('Riwayat Transaksi'),
          actions: const [NotificationBellButton()],
        ),
        body: const _HistoryTab(isOwner: true),
      );
    }

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Riwayat'),
        actions: const [NotificationBellButton()],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.secondary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.bodyBold,
          unselectedLabelStyle: AppTextStyles.body,
          tabs: const [
            Tab(text: 'Transaksi Saya'),
            Tab(text: 'Tertunda'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_HistoryTab(isOwner: false), _PendingTab()],
      ),
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab({required this.isOwner});

  final bool isOwner;

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref, {
    required bool isFrom,
    DateTime? currentFrom,
    DateTime? currentTo,
  }) async {
    final initial = (isFrom ? currentFrom : currentTo) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;

    final nextFrom = isFrom ? picked : currentFrom;
    final nextTo = isFrom ? currentTo : picked;
    await ref
        .read(salesHistoryControllerProvider.notifier)
        .setDateRange(nextFrom, nextTo);
  }

  KBadge _statusBadge(String status) {
    switch (status) {
      case 'completed':
        return KBadge.success('Selesai');
      case 'pending':
        return const KBadge(text: 'Tertunda', variant: KBadgeVariant.secondary);
      case 'voided':
        return KBadge.danger('Void');
      case 'cancelled':
        return const KBadge(text: 'Dibatalkan', variant: KBadgeVariant.neutral);
      default:
        return KBadge(text: status);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(salesHistoryControllerProvider);
    final stateValue = historyAsync.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bar Filter Tanggal
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.outline)),
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ActionChip(
                avatar: const Icon(Icons.date_range_outlined, size: 16),
                label: Text(
                  stateValue?.fromDate != null
                      ? 'Dari: ${formatDate(stateValue!.fromDate!)}'
                      : 'Dari: Semua',
                  style: AppTextStyles.captionBold,
                ),
                onPressed: () => _pickDate(
                  context,
                  ref,
                  isFrom: true,
                  currentFrom: stateValue?.fromDate,
                  currentTo: stateValue?.toDate,
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.date_range_outlined, size: 16),
                label: Text(
                  stateValue?.toDate != null
                      ? 'Sampai: ${formatDate(stateValue!.toDate!)}'
                      : 'Sampai: Semua',
                  style: AppTextStyles.captionBold,
                ),
                onPressed: () => _pickDate(
                  context,
                  ref,
                  isFrom: false,
                  currentFrom: stateValue?.fromDate,
                  currentTo: stateValue?.toDate,
                ),
              ),
              ActionChip(
                label: const Text('Hari Ini', style: AppTextStyles.caption),
                onPressed: () {
                  final today = DateTime.now();
                  ref
                      .read(salesHistoryControllerProvider.notifier)
                      .setDateRange(today, today);
                },
              ),
              ActionChip(
                label: const Text(
                  'Semua Tanggal',
                  style: AppTextStyles.caption,
                ),
                onPressed: () => ref
                    .read(salesHistoryControllerProvider.notifier)
                    .setDateRange(null, null),
              ),
            ],
          ),
        ),

        if (isOwner)
          _OwnerStatusFilterBar(selectedStatus: stateValue?.statusFilter),

        Expanded(
          child: historyAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat riwayat transaksi...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat riwayat transaksi.',
              onRetry: () =>
                  ref.read(salesHistoryControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              if (data.sales.isEmpty) {
                return StateView.empty(
                  icon: Icons.receipt_long_outlined,
                  message: 'Belum ada transaksi pada rentang ini.',
                  action: KButton(
                    text: 'Muat Ulang',
                    variant: KButtonVariant.secondary,
                    fullWidth: false,
                    onPressed: () => ref
                        .read(salesHistoryControllerProvider.notifier)
                        .refresh(),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(salesHistoryControllerProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: data.sales.length + (data.hasMore ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index >= data.sales.length) {
                      return Center(
                        child: KButton(
                          text: 'Muat Lagi',
                          variant: KButtonVariant.secondary,
                          fullWidth: false,
                          isLoading: data.isLoadingMore,
                          onPressed: () => ref
                              .read(salesHistoryControllerProvider.notifier)
                              .loadMore(),
                        ),
                      );
                    }

                    final sale = data.sales[index];
                    final time = sale.completedAt ?? sale.createdAt;
                    return KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => SaleDetailSheet.show(context, sale: sale),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sale.invoiceNo ?? 'Transaksi #${sale.id}',
                                  style: AppTextStyles.bodyBold,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${time != null ? formatDateTime(time.toLocal()) : '-'} │ ${sale.items.length} item',
                                  style: AppTextStyles.caption,
                                ),
                                if (sale.returnRequest != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Retur/Void: ${sale.returnRequest!.status}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              MoneyText(
                                amount: sale.total,
                                style: AppTextStyles.bodyBold,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              _statusBadge(sale.status),
                            ],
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

class _OwnerStatusFilterBar extends ConsumerWidget {
  const _OwnerStatusFilterBar({required this.selectedStatus});

  final String? selectedStatus;

  static const _options = [
    (label: 'Semua', value: null),
    (label: 'Selesai', value: 'completed'),
    (label: 'Tertunda', value: 'pending'),
    (label: 'Void', value: 'voided'),
    (label: 'Dibatalkan', value: 'cancelled'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: _options.map((opt) {
          final isSelected = selectedStatus == opt.value;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(opt.label),
              selected: isSelected,
              selectedColor: AppColors.secondary.withValues(alpha: 0.14),
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: isSelected ? AppColors.secondary : AppColors.outline,
              ),
              labelStyle: AppTextStyles.captionBold.copyWith(
                color: isSelected ? AppColors.secondary : AppColors.text,
              ),
              onSelected: (_) => ref
                  .read(salesHistoryControllerProvider.notifier)
                  .setStatusFilter(opt.value),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PendingTab extends ConsumerWidget {
  const _PendingTab();

  Future<void> _continuePay(
    BuildContext context,
    WidgetRef ref,
    Sale pendingSale,
  ) async {
    final result = await PaymentSheet.show(
      context,
      pendingSale: pendingSale,
      isPendingContinuation: true,
    );
    if (!context.mounted) return;

    if (result?.completedSale != null) {
      ref
          .read(pendingSalesControllerProvider.notifier)
          .markPaid(pendingSale.id);
      await PaymentSuccessDialog.show(context, sale: result!.completedSale!);
      return;
    }

    if (result?.stockConflictMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result!.stockConflictMessage!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    Sale pendingSale,
  ) async {
    final confirmed = await KConfirmDialog.show(
      context: context,
      title: 'Batalkan Transaksi Tertunda?',
      message:
          'Transaksi tertunda #${pendingSale.id} senilai ${formatRupiah(pendingSale.total)} akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(pendingSalesControllerProvider.notifier)
          .cancelPendingSale(pendingSale.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi tertunda dibatalkan.')),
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
            content: Text('Gagal membatalkan transaksi.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingSalesControllerProvider);

    return pendingAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat transaksi tertunda...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat transaksi tertunda.',
        onRetry: () =>
            ref.read(pendingSalesControllerProvider.notifier).refresh(),
      ),
      data: (pendingList) {
        if (pendingList.isEmpty) {
          return StateView.empty(
            icon: Icons.pause_circle_outline,
            message: 'Tidak ada transaksi tertunda saat ini.',
            action: KButton(
              text: 'Muat Ulang',
              variant: KButtonVariant.secondary,
              fullWidth: false,
              onPressed: () =>
                  ref.read(pendingSalesControllerProvider.notifier).refresh(),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(pendingSalesControllerProvider.notifier).refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: pendingList.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final sale = pendingList[index];
              final created = sale.createdAt;
              return KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => SaleDetailSheet.show(context, sale: sale),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tertunda #${sale.id}',
                                style: AppTextStyles.sectionTitle,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${created != null ? formatDateTime(created.toLocal()) : '-'} │ ${sale.items.length} item',
                                style: AppTextStyles.caption,
                              ),
                              if (sale.customer != null)
                                Text(
                                  'Pelanggan: ${sale.customer!.name}',
                                  style: AppTextStyles.caption,
                                ),
                            ],
                          ),
                        ),
                        MoneyText(
                          amount: sale.total,
                          style: AppTextStyles.sectionTitle,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: KButton(
                            text: 'Batalkan',
                            icon: Icons.close,
                            variant: KButtonVariant.danger,
                            fullWidth: false,
                            onPressed: () => _confirmCancel(context, ref, sale),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: KButton(
                            text: 'Bayar',
                            icon: Icons.payments_outlined,
                            variant: KButtonVariant.primary,
                            fullWidth: false,
                            onPressed: () => _continuePay(context, ref, sale),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
