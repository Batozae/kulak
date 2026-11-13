<?php

namespace App\Services;

use App\Models\Product;
use App\Repositories\ProductDailySaleRepository;
use Carbon\Carbon;

class PredictionEvaluator
{
    public function __construct(private ForecastService $forecast, private ProductDailySaleRepository $dailySales) {}

    public function evaluate(int $businessId, int $testDays): array
    {
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $testStart = $today->copy()->subDays($testDays);
        $products = Product::where('business_id', $businessId)->orderBy('id')->get();
        $included = [];
        $excluded = [];
        foreach ($products as $product) {
            $rows = $this->dailySales->simulatedForProduct($businessId, (int) $product->id, $testStart->copy()->subDays(56), $today->copy()->subDay());
            $records = [];
            foreach ($rows as $row) {
                $records[$row->date->toDateString()] = ['qty' => (int) $row->qty_sold, 'stockout' => (bool) $row->stockout_flag];
            }
            if (count($records) < 56 + $testDays) {
                $excluded[] = ['product_id' => $product->id, 'name' => $product->name, 'reason' => 'Data kurang dari 56 hari latih + periode uji.'];
                continue;
            }

            $included[] = $this->evaluateProduct($product, $records, $testStart, $today, $testDays);
        }

        $models = ['moving_average', 'exp_smoothing', 'seasonal_naive', 'simple_rule'];
        $totals = [];
        foreach (['adaptive', 'naive', 'simple_average'] as $kind) {
            $totals[$kind] = ['abs' => 0.0, 'actual' => 0.0, 'count' => 0];
        }
        $betterNaive = 0;
        $betterSimple = 0;
        $distribution = array_fill_keys($models, 0);
        foreach ($included as $result) {
            $distribution[$result['selected_model']]++;
            $adaptiveMae = $result['accuracy']['adaptive']['mae'];
            if ($adaptiveMae !== null && $adaptiveMae < $result['accuracy']['naive']['mae']) $betterNaive++;
            if ($adaptiveMae !== null && $adaptiveMae < $result['accuracy']['simple_average']['mae']) $betterSimple++;
            foreach ($totals as $kind => $_) {
                $metric = $result['accuracy'][$kind];
                $totals[$kind]['abs'] += $metric['absolute_error'];
                $totals[$kind]['actual'] += $metric['actual_sum'];
                $totals[$kind]['count'] += $metric['count'];
            }
        }
        $aggregateAccuracy = [];
        foreach ($totals as $kind => $sum) {
            $aggregateAccuracy[$kind] = [
                'mae' => $sum['count'] ? round($sum['abs'] / $sum['count'], 4) : null,
                'wape' => $sum['actual'] > 0 ? round($sum['abs'] / $sum['actual'], 4) : null,
                'observations' => $sum['count'],
            ];
        }

        $policies = ['fixed_threshold' => [], 'adaptive_threshold' => []];
        foreach ($included as $result) {
            foreach ($result['policy'] as $name => $policy) {
                foreach ($policy as $key => $value) $policies[$name][$key] = ($policies[$name][$key] ?? 0) + $value;
            }
        }
        foreach ($policies as &$policy) {
            $gapCount = $policy['warning_gap_count'] ?? 0;
            $gapSum = $policy['warning_gap_sum'] ?? 0;

            $policy['average_warning_gap_days'] = $gapCount > 0
                ? round($gapSum / $gapCount, 2)
                : null;

            unset($policy['warning_gap_sum'], $policy['warning_gap_count']);
        }
        unset($policy);

        return [
            'parameters' => ['business_id' => $businessId, 'test_days' => $testDays, 'training_days' => 56, 'origin_step_days' => 7, 'forecast_days' => 7, 'as_of_date' => $today->toDateString()],
            'excluded_products' => $excluded,
            'products' => $included,
            'aggregate' => [
                'accuracy' => $aggregateAccuracy,
                'adaptive_better_than_naive_products' => $betterNaive,
                'adaptive_better_than_simple_average_products' => $betterSimple,
                'selected_models' => $distribution,
                'policies' => $policies,
            ],
            'limitations' => [
                'Data yang dievaluasi berasal dari simulasi.',
                'Hari stockout diimputasi dari rata-rata tujuh hari non-stockout sebelumnya.',
                'Kebijakan stok hanya berbeda pada pemicu pemesanan.',
                'Hasil kebijakan bergantung pada nilai min_stock produk.',
            ],
        ];
    }

    private function evaluateProduct(Product $product, array $records, Carbon $testStart, Carbon $today, int $testDays): array
    {
        $scores = [];
        foreach (['adaptive', 'naive', 'simple_average'] as $kind) $scores[$kind] = ['absolute_error' => 0.0, 'actual_sum' => 0.0, 'count' => 0];
        $selected = [];
        $policy = [
            'fixed_threshold' => ['stockout_days' => 0, 'stockout_events' => 0, 'orders' => 0, 'warning_gap_sum' => 0.0, 'warning_gap_count' => 0],
            'adaptive_threshold' => ['stockout_days' => 0, 'stockout_events' => 0, 'orders' => 0, 'warning_gap_sum' => 0.0, 'warning_gap_count' => 0],
        ];
        $origins = [];
        for ($offset = 0; $offset + 7 <= $testDays; $offset += 7) $origins[] = $testStart->copy()->addDays($offset);
        foreach ($origins as $origin) {
            $trained = array_filter($records, fn ($date) => $date < $origin->toDateString(), ARRAY_FILTER_USE_KEY);
            $calculation = $this->forecast->calculate($product, $origin);
            $prediction = $calculation['prediction'];
            $selected[$prediction['model']] = ($selected[$prediction['model']] ?? 0) + 1;
            $trainValues = array_map(fn ($record) => $record['qty'], array_filter($trained, fn ($r) => !$r['stockout']));
            $simple = $trainValues === [] ? 0.0 : array_sum($trainValues) / count($trainValues);
            $naive = 0.0;
            foreach ($trained as $date => $record) if ($date < $origin->toDateString()) $naive = (float) $record['qty'];
            $forecast = $calculation['forecast'];
            for ($day = 0; $day < 7; $day++) {
                $date = $origin->copy()->addDays($day)->toDateString();
                $actual = $records[$date] ?? null;
                if (!$actual || $actual['stockout']) continue;
                foreach (['adaptive' => (float) $forecast[$day], 'naive' => $naive, 'simple_average' => $simple] as $kind => $predicted) {
                    $scores[$kind]['absolute_error'] += abs($predicted - $actual['qty']);
                    $scores[$kind]['actual_sum'] += $actual['qty'];
                    $scores[$kind]['count']++;
                }
            }
            $lead = (int) ($product->supplier?->lead_time_days ?: config('kulak.default_lead_time_days', 3));
            $cover = (int) ($product->target_cover_days ?: config('kulak.default_target_cover_days', 7));
            $orderQty = (int) ceil($simple * $cover);
            $demand = array_map(fn ($i) => $records[$origin->copy()->addDays($i)->toDateString()]['qty'] ?? 0, range(0, 6));
            $policy = $this->simulatePolicies($policy, $demand, (int) $product->stock_qty, (int) $product->min_stock, (int) $prediction['reorder_point'], $orderQty, $lead, $simple);
        }
        $accuracy = [];
        foreach ($scores as $name => $score) {
            $accuracy[$name] = [
                'mae' => $score['count'] ? round($score['absolute_error'] / $score['count'], 4) : null,
                'wape' => $score['actual_sum'] > 0 ? round($score['absolute_error'] / $score['actual_sum'], 4) : null,
                'absolute_error' => $score['absolute_error'], 'actual_sum' => $score['actual_sum'], 'count' => $score['count'],
            ];
        }
        $selectedModel = array_keys($selected)[0] ?? 'none';
        $policy = $this->finishPolicy($policy);
        return ['product' => ['id' => $product->id, 'name' => $product->name], 'selected_model' => $selectedModel, 'model_distribution' => $selected, 'accuracy' => $accuracy, 'policy' => $policy];
    }

    private function simulatePolicies(array $stats, array $demands, int $initialStock, int $minimum, int $reorderPoint, int $orderQty, int $lead, float $average): array
    {
        foreach (['fixed_threshold' => $minimum, 'adaptive_threshold' => $reorderPoint] as $name => $threshold) {
            $stock = $initialStock;
            $arrival = null;
            $open = false;
            $inEvent = false;
            foreach ($demands as $day => $demand) {
                if ($arrival === $day) { $stock += $orderQty; $arrival = null; $open = false; }
                if (!$open && $stock <= $threshold && $orderQty > 0) {
                    $stats[$name]['orders']++;
                    $open = true;
                    $arrival = $day + $lead;
                    $daysLeft = $average > 0 ? $stock / $average : 0;
                    $stats[$name]['warning_gap_sum'] += max(0, $daysLeft);
                    $stats[$name]['warning_gap_count']++;
                }
                $sold = min($stock, $demand);
                if ($sold < $demand) {
                    $stats[$name]['stockout_days']++;
                    if (!$inEvent) $stats[$name]['stockout_events']++;
                    $inEvent = true;
                } else $inEvent = false;
                $stock -= $sold;
            }
        }
        return $stats;
    }

    private function finishPolicy(array $policies): array
    {
        foreach ($policies as &$policy) {
            $policy['average_warning_gap_days'] = $policy['warning_gap_count'] ? round($policy['warning_gap_sum'] / $policy['warning_gap_count'], 2) : null;
            unset($policy['warning_gap_sum'], $policy['warning_gap_count']);
        }
        return $policies;
    }
}
