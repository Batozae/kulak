import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/k_badge.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/prediction_controller.dart';

/// Halaman detail prediksi produk (/prediction/:productId).
class PredictionDetailPage extends ConsumerWidget {
  const PredictionDetailPage({super.key, required this.productId});

  final int productId;

  String _confidenceLabel(String c) {
    switch (c) {
      case 'high':
        return 'Tinggi';
      case 'medium':
        return 'Sedang';
      case 'low':
      default:
        return 'Rendah';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(predictionDetailProvider(productId));

    return AppScaffold(
      centerContent: false,
      appBar: AppBar(title: const Text('Detail Prediksi')),
      body: detailAsync.when(
        loading: () =>
            const StateView.loading(message: 'Memuat detail prediksi...'),
        error: (err, _) => StateView.error(
          message: err is ApiException
              ? err.message
              : 'Gagal memuat detail prediksi.',
          onRetry: () => ref.invalidate(predictionDetailProvider(productId)),
        ),
        data: (detail) {
          final p = detail.prediction;
          final historySpots = <FlSpot>[];
          for (var i = 0; i < detail.history.length; i++) {
            historySpots.add(
              FlSpot(i.toDouble(), detail.history[i].qtySold.toDouble()),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              // Ringkasan Produk & Parameter Prediksi
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.product?.name ?? 'Produk #$productId',
                                style: AppTextStyles.screenTitle,
                              ),
                              Text(
                                p.supplier?.name ?? 'Tanpa Supplier',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        KBadge(
                          text: 'Kelas ${p.abc}',
                          variant: KBadgeVariant.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (p.needsRestock ||
                            (p.product != null &&
                                p.product!.stockQty <= p.reorderPoint))
                          KBadge.danger(
                            'Perlu belanja',
                            icon: Icons.warning_amber_outlined,
                          ),
                        if (p.fallbackUsed)
                          const KBadge(
                            text: 'Aturan sederhana',
                            variant: KBadgeVariant.neutral,
                          ),
                        KBadge(
                          text: 'Model: ${p.model}',
                          variant: KBadgeVariant.secondary,
                        ),
                        KBadge(
                          text: 'Keyakinan: ${_confidenceLabel(p.confidence)}',
                          variant: KBadgeVariant.neutral,
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Divider(height: 1, color: AppColors.outline),
                    ),
                    _MetricRow(
                      label: 'Stok Saat Ini',
                      value:
                          '${p.product?.stockQty ?? 0} ${p.product?.unit ?? ''}',
                    ),
                    _MetricRow(
                      label: 'Laju Harian',
                      value: '${p.dailyRate.toStringAsFixed(2)} / hari',
                    ),
                    _MetricRow(
                      label: 'Sisa Hari',
                      value: p.daysLeft != null
                          ? '${p.daysLeft!.toStringAsFixed(1)} hari'
                          : '-',
                    ),
                    _MetricRow(
                      label: 'Stok Pengaman (Safety Stock)',
                      value: '${p.safetyStock} ${p.product?.unit ?? ''}',
                    ),
                    _MetricRow(
                      label: 'Titik Pesan Ulang (ROP)',
                      value: '${p.reorderPoint} ${p.product?.unit ?? ''}',
                    ),
                    _MetricRow(
                      label: 'Saran Belanja',
                      value: '${p.suggestedQty} ${p.product?.unit ?? ''}',
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Estimasi Biaya', style: AppTextStyles.body),
                        MoneyText(
                          amount: p.estCost,
                          style: AppTextStyles.sectionTitle,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Grafik History 30 Hari
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Riwayat Penjualan 30 Hari',
                      style: AppTextStyles.sectionTitle,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (historySpots.isEmpty)
                      const StateView.empty(
                        icon: Icons.show_chart_outlined,
                        message: 'Belum ada data penjualan 30 hari terakhir.',
                      )
                    else
                      SizedBox(
                        height: 200,
                        child: LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: true),
                            titlesData: const FlTitlesData(
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: historySpots,
                                isCurved: true,
                                color: AppColors.secondary,
                                barWidth: 3,
                                dotData: const FlDotData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Tabel Backtest
              KCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Evaluasi Model (Backtest)',
                      style: AppTextStyles.sectionTitle,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (detail.backtests.isEmpty)
                      const Text(
                        'Belum ada hasil backtest untuk produk ini.',
                        style: AppTextStyles.caption,
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Model')),
                            DataColumn(label: Text('MAE')),
                            DataColumn(label: Text('WAPE')),
                            DataColumn(label: Text('Dipilih')),
                          ],
                          rows: detail.backtests.map((b) {
                            return DataRow(
                              cells: [
                                DataCell(Text(b.model)),
                                DataCell(
                                  Text(b.mae?.toStringAsFixed(2) ?? '-'),
                                ),
                                DataCell(
                                  Text(
                                    b.wape != null
                                        ? '${(b.wape! * 100).toStringAsFixed(1)}%'
                                        : '-',
                                  ),
                                ),
                                DataCell(
                                  b.selected
                                      ? KBadge.success('Terpilih')
                                      : const Text('-'),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.body),
          Text(value, style: AppTextStyles.bodyBold),
        ],
      ),
    );
  }
}
