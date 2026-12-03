import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/session/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../../approval/presentation/controllers/approval_controller.dart';
import '../../../notification/presentation/widgets/notification_bell_button.dart';
import '../../../prediction/presentation/controllers/prediction_controller.dart';
import '../../../report/presentation/controllers/report_controller.dart';
import '../../../stock/presentation/controllers/stock_controller.dart';

/// Halaman Dasbor Pemilik (Modul 8B).
/// Memakai ulang provider/repository dari modul report, prediction, approval, dan stock.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(todayMetricsProvider);
    ref.invalidate(sevenDayTrendProvider);
    ref.invalidate(inventorySummaryProvider);
    await Future.wait([
      ref.read(restockPredictionListControllerProvider.notifier).refresh(),
      ref.read(approvalListControllerProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final isWide =
        MediaQuery.of(context).size.width > AppSpacing.dualPanelBreakpoint;

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(
        title: const Text('Dasbor'),
        actions: [
          const NotificationBellButton(),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshAll(ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Header Ringkas Usaha & Tanggal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session?.businessName ?? 'Ringkasan Usaha',
                        style: AppTextStyles.screenTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hari ini, ${formatDate(DateTime.now())}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4 Kartu KPI Utama
            if (isWide) ...[
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _TodaySalesCard()),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: _TodayProfitCard()),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _NeedsRestockCard()),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: _PendingApprovalsCard()),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _TodayBreakdownCard()),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: _InventorySummaryDashboardCard()),
                ],
              ),
            ] else ...[
              const _TodaySalesCard(),
              const SizedBox(height: AppSpacing.md),
              const _TodayProfitCard(),
              const SizedBox(height: AppSpacing.md),
              const _NeedsRestockCard(),
              const SizedBox(height: AppSpacing.md),
              const _PendingApprovalsCard(),
              const SizedBox(height: AppSpacing.lg),
              const _TodayBreakdownCard(),
              const SizedBox(height: AppSpacing.md),
              const _InventorySummaryDashboardCard(),
            ],

            const SizedBox(height: AppSpacing.lg),
            const _SevenDayTrendCard(),

            const SizedBox(height: AppSpacing.lg),
            const _RestockPriorityCard(),

            const SizedBox(height: AppSpacing.lg),
            const _QuickAccessSection(),
          ],
        ),
      ),
    );
  }
}

class _TodaySalesCard extends ConsumerWidget {
  const _TodaySalesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncMetrics = ref.watch(todayMetricsProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: asyncMetrics.when(
        loading: () => const StateView.loading(message: 'Memuat penjualan...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat penjualan hari ini.',
          onRetry: () => ref.invalidate(todayMetricsProvider),
        ),
        data: (data) {
          final delta = data.comparison.deltaFor('net_sales');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Penjualan Hari Ini',
                    style: AppTextStyles.caption,
                  ),
                  if (delta != null && delta.pct != null)
                    delta.pct! >= 0
                        ? KBadge.success(
                            '+${delta.pct!.toStringAsFixed(1)}% vs kemarin',
                          )
                        : KBadge.danger(
                            '${delta.pct!.toStringAsFixed(1)}% vs kemarin',
                          ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              MoneyText(
                amount: data.summary.netSales,
                textAlign: TextAlign.left,
                style: AppTextStyles.totalAmount,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${data.summary.transactions} transaksi selesai | ${data.summary.itemsSold} item terjual',
                style: AppTextStyles.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TodayProfitCard extends ConsumerWidget {
  const _TodayProfitCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncMetrics = ref.watch(todayMetricsProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: asyncMetrics.when(
        loading: () => const StateView.loading(message: 'Memuat laba kotor...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat laba hari ini.',
          onRetry: () => ref.invalidate(todayMetricsProvider),
        ),
        data: (data) {
          final delta = data.comparison.deltaFor('gross_profit');
          final margin = data.summary.marginPct;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Laba Kotor Hari Ini',
                    style: AppTextStyles.caption,
                  ),
                  if (delta != null && delta.pct != null)
                    delta.pct! >= 0
                        ? KBadge.success(
                            '+${delta.pct!.toStringAsFixed(1)}% vs kemarin',
                          )
                        : KBadge.danger(
                            '${delta.pct!.toStringAsFixed(1)}% vs kemarin',
                          ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              MoneyText(
                amount: data.summary.grossProfit,
                textAlign: TextAlign.left,
                style: AppTextStyles.totalAmount,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                margin != null
                    ? 'Margin: ${margin.toStringAsFixed(1)}% | Rata-rata: ${formatRupiah(data.summary.avgBasket)}'
                    : 'Margin: - | Rata-rata: ${formatRupiah(data.summary.avgBasket)}',
                style: AppTextStyles.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NeedsRestockCard extends ConsumerWidget {
  const _NeedsRestockCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restockAsync = ref.watch(restockPredictionListControllerProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.go('/predictions'),
      child: restockAsync.when(
        loading: () => const StateView.loading(message: 'Memuat prediksi...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat saran belanja.',
          onRetry: () => ref
              .read(restockPredictionListControllerProvider.notifier)
              .refresh(),
        ),
        data: (data) {
          final count = data.total;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Perlu Belanja', style: AppTextStyles.caption),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    count == 0 ? 'Semua aman' : '$count produk',
                    style: AppTextStyles.totalAmount,
                  ),
                  if (count > 0)
                    KBadge.danger(
                      'Perlu belanja',
                      icon: Icons.warning_amber_outlined,
                    )
                  else
                    KBadge.success('Stok aman'),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Ketuk untuk melihat saran restock',
                style: AppTextStyles.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PendingApprovalsCard extends ConsumerWidget {
  const _PendingApprovalsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approvalsAsync = ref.watch(approvalListControllerProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push('/approvals'),
      child: approvalsAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat persetujuan...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat persetujuan.',
          onRetry: () =>
              ref.read(approvalListControllerProvider.notifier).refresh(),
        ),
        data: (data) {
          final count = data.pendingCount;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Persetujuan Menunggu', style: AppTextStyles.caption),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    count == 0 ? 'Tidak ada' : '$count pengajuan',
                    style: AppTextStyles.totalAmount,
                  ),
                  if (count > 0)
                    const KBadge(
                      text: 'Menunggu',
                      variant: KBadgeVariant.secondary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Pengajuan void & refund kasir',
                style: AppTextStyles.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TodayBreakdownCard extends ConsumerWidget {
  const _TodayBreakdownCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncMetrics = ref.watch(todayMetricsProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: asyncMetrics.when(
        loading: () => const StateView.loading(message: 'Memuat rincian...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat rincian transaksi.',
          onRetry: () => ref.invalidate(todayMetricsProvider),
        ),
        data: (data) {
          final s = data.summary;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Rincian Penjualan Hari Ini',
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: AppSpacing.sm),
              _BreakdownRow('Penjualan Kotor', formatRupiah(s.grossSales)),
              _BreakdownRow(
                'Diskon Diberikan',
                '-${formatRupiah(s.discountTotal)}',
              ),
              _BreakdownRow(
                'Refund / Void (${s.voidedCount})',
                '-${formatRupiah(s.refundsTotal)}',
                valueColor: s.refundsTotal > 0 ? AppColors.danger : null,
              ),
              const Divider(height: AppSpacing.md, color: AppColors.outline),
              _BreakdownRow(
                'Pembayaran Tunai',
                formatRupiah(s.cashMethodAmount),
              ),
              _BreakdownRow(
                'Pembayaran QRIS',
                formatRupiah(s.qrisMethodAmount),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InventorySummaryDashboardCard extends ConsumerWidget {
  const _InventorySummaryDashboardCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(inventorySummaryProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.go('/inventory?tab=4'),
      child: summaryAsync.when(
        loading: () => const StateView.loading(message: 'Memuat inventaris...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat ringkasan stok.',
          onRetry: () => ref.invalidate(inventorySummaryProvider),
        ),
        data: (inv) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Kondisi Inventaris', style: AppTextStyles.sectionTitle),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _BreakdownRow(
                'Total Nilai Stok',
                formatRupiah(inv.totalStockValue),
              ),
              _BreakdownRow('Produk Aktif', '${inv.productsCount} produk'),
              _BreakdownRow(
                'Stok Menipis',
                '${inv.lowStockCount} produk',
                valueColor: inv.lowStockCount > 0 ? AppColors.secondary : null,
              ),
              _BreakdownRow(
                'Stok Habis',
                '${inv.outOfStockCount} produk',
                valueColor: inv.outOfStockCount > 0 ? AppColors.danger : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RestockPriorityCard extends ConsumerWidget {
  const _RestockPriorityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restockAsync = ref.watch(restockPredictionListControllerProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Prioritas Restock Segera',
                style: AppTextStyles.sectionTitle,
              ),
              InkWell(
                onTap: () => context.go('/predictions'),
                child: Text(
                  'Lihat Semua',
                  style: AppTextStyles.captionBold.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          restockAsync.when(
            loading: () =>
                const StateView.loading(message: 'Memuat prioritas restock...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat daftar restock.',
              onRetry: () => ref
                  .read(restockPredictionListControllerProvider.notifier)
                  .refresh(),
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return const StateView.empty(
                  icon: Icons.check_circle_outline,
                  message:
                      'Semua stok produk berada di atas titik pesan ulang.',
                );
              }
              final topItems = data.items.take(4).toList();
              return Column(
                children: [
                  for (var i = 0; i < topItems.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: AppSpacing.md,
                        color: AppColors.outline,
                      ),
                    InkWell(
                      onTap: topItems[i].product != null
                          ? () => context.push(
                              '/prediction/${topItems[i].product!.id}',
                            )
                          : null,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topItems[i].product?.name ?? '-',
                                  style: AppTextStyles.bodyBold,
                                ),
                                Text(
                                  'Stok: ${topItems[i].product?.stockQty ?? 0} ${topItems[i].product?.unit ?? ''} | ROP: ${topItems[i].reorderPoint} | Saran: ${topItems[i].suggestedQty}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              MoneyText(
                                amount: topItems[i].estCost,
                                style: AppTextStyles.bodyBold,
                              ),
                              Text(
                                'Kelas ${topItems[i].abc}',
                                style: AppTextStyles.captionBold.copyWith(
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuickAccessSection extends StatelessWidget {
  const _QuickAccessSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Akses Cepat', style: AppTextStyles.sectionTitle),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ActionChip(
              avatar: const Icon(Icons.assessment_outlined, size: 18),
              label: const Text('Laporan Lengkap'),
              onPressed: () => context.go('/reports'),
            ),
            ActionChip(
              avatar: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Faktur Pembelian'),
              onPressed: () => context.go('/inventory?tab=3'),
            ),
            ActionChip(
              avatar: const Icon(Icons.schedule_outlined, size: 18),
              label: const Text('Pantau Shift'),
              onPressed: () => context.push('/shifts'),
            ),
            ActionChip(
              avatar: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Riwayat Transaksi'),
              onPressed: () => context.push('/sales-history'),
            ),
          ],
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.body),
          Text(
            value,
            style: AppTextStyles.bodyBold.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _SevenDayTrendCard extends ConsumerWidget {
  const _SevenDayTrendCard();

  String _shortBucket(String bucket) {
    final parts = bucket.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}';
    }
    return bucket;
  }

  String _compactMoney(double value) {
    if (value >= 1000000) {
      final jt = value / 1000000;
      return '${jt.toStringAsFixed(jt % 1 == 0 ? 0 : 1)}jt';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()}rb';
    }
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendAsync = ref.watch(sevenDayTrendProvider);

    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tren Penjualan 7 Hari Terakhir',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.md),
          trendAsync.when(
            loading: () => const StateView.loading(message: 'Memuat tren...'),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat grafik tren 7 hari.',
              onRetry: () => ref.invalidate(sevenDayTrendProvider),
            ),
            data: (points) {
              if (points.isEmpty) {
                return const StateView.empty(
                  icon: Icons.show_chart_outlined,
                  message: 'Belum ada transaksi dalam 7 hari terakhir.',
                );
              }

              final spots = <FlSpot>[];
              double maxVal = 0;
              for (var i = 0; i < points.length; i++) {
                final val = points[i].netSales.toDouble();
                spots.add(FlSpot(i.toDouble(), val));
                if (val > maxVal) maxVal = val;
              }
              final chartMaxY = maxVal <= 0 ? 10000.0 : (maxVal * 1.2);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = math.max(
                    constraints.maxWidth,
                    points.length * 56.0,
                  );

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth,
                      height: 220,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.sm,
                          right: AppSpacing.md,
                        ),
                        child: LineChart(
                          LineChartData(
                            minY: 0,
                            maxY: chartMaxY,
                            gridData: const FlGridData(
                              show: true,
                              drawVerticalLine: false,
                            ),
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipItems: (touchedSpots) {
                                  return touchedSpots.map((spot) {
                                    final idx = spot.x.toInt();
                                    final label =
                                        (idx >= 0 && idx < points.length)
                                        ? points[idx].bucket
                                        : '';
                                    return LineTooltipItem(
                                      '$label\n${formatRupiah(spot.y.round())}',
                                      AppTextStyles.captionBold.copyWith(
                                        color: AppColors.field,
                                      ),
                                    );
                                  }).toList();
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 48,
                                  getTitlesWidget: (value, meta) => Text(
                                    _compactMoney(value),
                                    style: AppTextStyles.caption,
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  reservedSize: 28,
                                  getTitlesWidget: (value, meta) {
                                    final idx = value.toInt();
                                    if (idx < 0 ||
                                        idx >= points.length ||
                                        value != idx.toDouble()) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.xs,
                                      ),
                                      child: Text(
                                        _shortBucket(points[idx].bucket),
                                        style: AppTextStyles.caption,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: spots,
                                isCurved: true,
                                preventCurveOverShooting: true,
                                color: AppColors.secondary,
                                barWidth: 3,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.secondary.withValues(
                                    alpha: 0.10,
                                  ),
                                ),
                                dotData: const FlDotData(show: true),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
