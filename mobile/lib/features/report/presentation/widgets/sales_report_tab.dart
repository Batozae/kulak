import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_button.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../../data/models/report_models.dart';
import '../controllers/report_controller.dart';
import '../controllers/report_export_controller.dart';
import 'report_export_sheet.dart';

/// Sub-tab Penjualan: KPI + Perbandingan, Grafik Tren, dan Penjualan per Kategori.
class SalesReportTab extends ConsumerWidget {
  const SalesReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(salesOverviewProvider);
    final trendAsync = ref.watch(salesTrendProvider);
    final granularity = ref.watch(trendGranularityProvider);

    return overviewAsync.when(
      loading: () =>
          const StateView.loading(message: 'Memuat laporan penjualan...'),
      error: (err, _) => StateView.error(
        message: err is ApiException
            ? err.message
            : 'Gagal memuat laporan penjualan.',
        onRetry: () {
          ref.invalidate(salesOverviewProvider);
          ref.invalidate(salesTrendProvider);
        },
      ),
      data: (overview) {
        final isWide =
            MediaQuery.of(context).size.width > AppSpacing.dualPanelBreakpoint;

        final leftColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: KButton(
                text: 'Ekspor Laporan',
                icon: Icons.download_outlined,
                variant: KButtonVariant.secondary,
                fullWidth: false,
                onPressed: () {
                  ref
                      .read(reportExportControllerProvider.notifier)
                      .clearError();
                  ReportExportSheet.show(
                    context,
                    target: ReportExportTarget.summary,
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _KpiSection(
              summary: overview.summary,
              comparison: overview.comparison,
            ),
            const SizedBox(height: AppSpacing.lg),
            _TrendSection(
              trendAsync: trendAsync,
              granularity: granularity,
              onGranularityChanged: (g) =>
                  ref.read(trendGranularityProvider.notifier).setGranularity(g),
              onRetry: () => ref.invalidate(salesTrendProvider),
            ),
          ],
        );

        final rightColumn = _ByCategorySection(byCategory: overview.byCategory);

        if (isWide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: leftColumn),
                const SizedBox(width: AppSpacing.lg),
                Expanded(flex: 2, child: rightColumn),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leftColumn,
              const SizedBox(height: AppSpacing.lg),
              rightColumn,
            ],
          ),
        );
      },
    );
  }
}

class _KpiSection extends StatelessWidget {
  const _KpiSection({required this.summary, required this.comparison});

  final ReportSummaryModel summary;
  final ReportComparisonModel comparison;

  Widget _deltaBadge(String field) {
    final delta = comparison.deltaFor(field);
    if (delta == null || delta.pct == null) return const SizedBox.shrink();
    final pct = delta.pct!;
    final sign = pct >= 0 ? '+' : '';
    final text = '$sign${pct.toStringAsFixed(1)}%';
    return pct >= 0 ? KBadge.success(text) : KBadge.danger(text);
  }

  @override
  Widget build(BuildContext context) {
    final card1 = _KpiCard(
      label: 'Penjualan Bersih (Net)',
      value: MoneyText(
        amount: summary.netSales,
        textAlign: TextAlign.left,
        style: AppTextStyles.sectionTitle,
      ),
      trailing: _deltaBadge('net_sales'),
    );
    final card2 = _KpiCard(
      label: 'Laba Kotor',
      value: MoneyText(
        amount: summary.grossProfit,
        textAlign: TextAlign.left,
        style: AppTextStyles.sectionTitle,
      ),
      trailing: _deltaBadge('gross_profit'),
    );
    final card3 = _KpiCard(
      label: 'Margin Laba',
      value: Text(
        summary.marginPct != null
            ? '${summary.marginPct!.toStringAsFixed(1)}%'
            : '-',
        style: AppTextStyles.sectionTitle,
      ),
    );
    final card4 = _KpiCard(
      label: 'Transaksi Selesai',
      value: Text('${summary.transactions}', style: AppTextStyles.sectionTitle),
      trailing: _deltaBadge('transactions'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: card1),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: card2),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: card3),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: card4),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        KCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              _MoneyRow(
                label: 'Penjualan Kotor (Gross)',
                amount: summary.grossSales,
              ),
              const SizedBox(height: AppSpacing.xs),
              _MoneyRow(
                label: 'Total Refund/Void',
                amount: -summary.refundsTotal,
                color: AppColors.danger,
              ),
              const SizedBox(height: AppSpacing.xs),
              _MoneyRow(label: 'HPP (COGS)', amount: summary.cogs),
              const SizedBox(height: AppSpacing.xs),
              _MoneyRow(
                label: 'Rata-rata Keranjang',
                amount: summary.avgBasket,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Divider(height: 1, color: AppColors.outline),
              ),
              _MoneyRow(
                label: 'Pembayaran Tunai',
                amount: summary.cashMethodAmount,
              ),
              const SizedBox(height: AppSpacing.xs),
              _MoneyRow(
                label: 'Pembayaran QRIS',
                amount: summary.qrisMethodAmount,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, this.trailing});

  final String label;
  final Widget value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: value),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.xs),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.amount, this.color});

  final String label;
  final int amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.body),
        MoneyText(
          amount: amount,
          style: AppTextStyles.bodyBold.copyWith(color: color),
        ),
      ],
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({
    required this.trendAsync,
    required this.granularity,
    required this.onGranularityChanged,
    required this.onRetry,
  });

  final AsyncValue<List<TrendPointModel>> trendAsync;
  final String granularity;
  final ValueChanged<String> onGranularityChanged;
  final VoidCallback onRetry;

  String _shortBucket(String bucket) {
    final parts = bucket.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}';
    }
    if (parts.length == 2 && parts[1].startsWith('W')) {
      return parts[1];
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
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              const Text(
                'Tren Penjualan Bersih',
                style: AppTextStyles.sectionTitle,
              ),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final opt in [
                    (label: 'Hari', value: 'day'),
                    (label: 'Minggu', value: 'week'),
                    (label: 'Bulan', value: 'month'),
                  ])
                    ChoiceChip(
                      label: Text(opt.label),
                      selected: granularity == opt.value,
                      selectedColor: AppColors.secondary.withValues(
                        alpha: 0.14,
                      ),
                      backgroundColor: AppColors.background,
                      side: BorderSide(
                        color: granularity == opt.value
                            ? AppColors.secondary
                            : AppColors.outline,
                      ),
                      labelStyle: AppTextStyles.captionBold.copyWith(
                        color: granularity == opt.value
                            ? AppColors.secondary
                            : AppColors.text,
                      ),
                      onSelected: (_) => onGranularityChanged(opt.value),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          trendAsync.when(
            loading: () => const StateView.loading(message: 'Memuat tren...'),
            error: (err, _) => StateView.error(
              message: err is ApiException ? err.message : 'Gagal memuat tren.',
              onRetry: onRetry,
            ),
            data: (points) {
              if (points.isEmpty) {
                return const StateView.empty(
                  icon: Icons.show_chart_outlined,
                  message: 'Belum ada data tren pada rentang ini.',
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
                      height: 240,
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

class _ByCategorySection extends StatelessWidget {
  const _ByCategorySection({required this.byCategory});

  final ByCategoryReportModel byCategory;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Penjualan per Kategori',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            byCategory.note ?? 'Catatan: jumlah kategori dapat sedikit melebihi net_sales karena diskon transaksi tidak dialokasikan ke item.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          if (byCategory.items.isEmpty)
            const StateView.empty(
              icon: Icons.category_outlined,
              message: 'Belum ada penjualan kategori pada rentang ini.',
            )
          else
            for (var i = 0; i < byCategory.items.length; i++) ...[
              if (i > 0)
                const Divider(height: AppSpacing.md, color: AppColors.outline),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          byCategory.items[i].categoryName,
                          style: AppTextStyles.bodyBold,
                        ),
                        Text(
                          '${byCategory.items[i].qty} terjual',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        amount: byCategory.items[i].netSales,
                        style: AppTextStyles.bodyBold,
                      ),
                      MoneyText(
                        amount: byCategory.items[i].grossProfit,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
