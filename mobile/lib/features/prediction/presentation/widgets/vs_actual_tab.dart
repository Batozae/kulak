import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/k_card.dart';
import '../../../../core/widgets/state_view.dart';
import '../controllers/prediction_controller.dart';

/// Sub-tab Prediksi vs Realisasi (menggunakan data simulasi).
class VsActualTab extends ConsumerWidget {
  const VsActualTab({super.key});

  static const _dayOptions = [7, 14, 30];

  String _shortDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}';
    }
    return isoDate;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vsAsync = ref.watch(vsActualControllerProvider);
    final allPredictions = ref.watch(allPredictionListControllerProvider).value;
    final products = (allPredictions?.items ?? const [])
        .where((p) => p.product != null)
        .map((p) => p.product!)
        .toList();
    final current = vsAsync.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Banner tetap "Data simulasi"
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: KCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(
                  Icons.science_outlined,
                  color: AppColors.secondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: Text(
                    'Data simulasi: perbandingan laju prediksi dengan rata-rata penjualan aktual 7 hari berikutnya.',
                    style: AppTextStyles.captionBold,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Filter Produk & Rentang Hari
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<int?>(
                  initialValue: current?.productId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Semua Produk',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    filled: true,
                    fillColor: AppColors.field,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusButton,
                      ),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua Produk'),
                    ),
                    ...products.map(
                      (p) => DropdownMenuItem<int?>(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (val) => ref
                      .read(vsActualControllerProvider.notifier)
                      .setProduct(val),
                ),
              ),
              Wrap(
                spacing: AppSpacing.xs,
                children: _dayOptions.map((d) {
                  final selected = (current?.days ?? 14) == d;
                  return ChoiceChip(
                    label: Text('$d Hari'),
                    selected: selected,
                    selectedColor: AppColors.secondary.withValues(alpha: 0.14),
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: selected ? AppColors.secondary : AppColors.outline,
                    ),
                    labelStyle: AppTextStyles.captionBold.copyWith(
                      color: selected ? AppColors.secondary : AppColors.text,
                    ),
                    onSelected: (_) => ref
                        .read(vsActualControllerProvider.notifier)
                        .setDays(d),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Expanded(
          child: vsAsync.when(
            loading: () => const StateView.loading(
              message: 'Memuat perbandingan prediksi vs realisasi...',
            ),
            error: (err, _) => StateView.error(
              message: err is ApiException
                  ? err.message
                  : 'Gagal memuat data perbandingan.',
              onRetry: () =>
                  ref.read(vsActualControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              if (data.points.isEmpty) {
                return const StateView.empty(
                  icon: Icons.show_chart_outlined,
                  message: 'Belum ada titik perbandingan lengkap pada rentang hari ini.',
                );
              }

              final predSpots = <FlSpot>[];
              final actualSpots = <FlSpot>[];
              double maxVal = 0;
              for (var i = 0; i < data.points.length; i++) {
                final pt = data.points[i];
                predSpots.add(FlSpot(i.toDouble(), pt.predictedDailyRate));
                actualSpots.add(FlSpot(i.toDouble(), pt.actualDailyAvg));
                if (pt.predictedDailyRate > maxVal) {
                  maxVal = pt.predictedDailyRate;
                }
                if (pt.actualDailyAvg > maxVal) {
                  maxVal = pt.actualDailyAvg;
                }
              }
              final chartMaxY = maxVal <= 0
                  ? 5.0
                  : (maxVal * 1.2).ceilToDouble();

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  KCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Grafik Laju Harian',
                              style: AppTextStyles.sectionTitle,
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Prediksi',
                                  style: AppTextStyles.captionBold.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  'Aktual',
                                  style: AppTextStyles.captionBold.copyWith(
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final chartWidth = math.max(
                              constraints.maxWidth,
                              data.points.length * 48.0,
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
                                              final isPred = spot.barIndex == 0;
                                              final label = isPred
                                                  ? 'Prediksi'
                                                  : 'Aktual';
                                              return LineTooltipItem(
                                                '$label: ${spot.y.toStringAsFixed(2)}',
                                                AppTextStyles.captionBold
                                                    .copyWith(
                                                      color: AppColors.field,
                                                    ),
                                              );
                                            }).toList();
                                          },
                                        ),
                                      ),
                                      titlesData: FlTitlesData(
                                        topTitles: const AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: false,
                                          ),
                                        ),
                                        rightTitles: const AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: false,
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 36,
                                            getTitlesWidget: (value, meta) =>
                                                Text(
                                                  value.toStringAsFixed(0),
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
                                                  idx >= data.points.length ||
                                                  value != idx.toDouble()) {
                                                return const SizedBox.shrink();
                                              }
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  top: AppSpacing.xs,
                                                ),
                                                child: Text(
                                                  _shortDate(
                                                    data.points[idx].computedOn,
                                                  ),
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
                                          spots: predSpots,
                                          isCurved: true,
                                          preventCurveOverShooting: true,
                                          color: AppColors.primary,
                                          barWidth: 3,
                                          belowBarData: BarAreaData(
                                            show: true,
                                            color: AppColors.primary.withValues(
                                              alpha: 0.08,
                                            ),
                                          ),
                                          dotData: const FlDotData(show: true),
                                        ),
                                        LineChartBarData(
                                          spots: actualSpots,
                                          isCurved: true,
                                          preventCurveOverShooting: true,
                                          color: AppColors.secondary,
                                          barWidth: 3,
                                          belowBarData: BarAreaData(
                                            show: true,
                                            color: AppColors.secondary
                                                .withValues(alpha: 0.08),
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
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final pt in data.points) ...[
                    KCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pt.computedOn,
                                style: AppTextStyles.bodyBold,
                              ),
                              Text(
                                'Model: ${pt.model}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Pred: ${pt.predictedDailyRate.toStringAsFixed(2)} | Akt: ${pt.actualDailyAvg.toStringAsFixed(2)}',
                                style: AppTextStyles.body,
                              ),
                              Text(
                                'Galat abs: ${pt.absError.toStringAsFixed(2)}',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
