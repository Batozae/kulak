<?php

namespace App\Services;

use App\Models\Product;
use App\Repositories\ProductDailySaleRepository;
use Carbon\Carbon;

class PredictionEvaluator
{
    public function __construct(private ForecastService $forecast, private ProductDailySaleRepository $dailySales) {}

    public function evaluate(int $businessId, int $testDays, ?Carbon $asOf = null): array
    {
        $asOf = ($asOf ?? Carbon::now('Asia/Jakarta'))->copy()->timezone('Asia/Jakarta')->startOfDay();
        $testStart = $asOf->copy()->subDays($testDays);
        $products = Product::where('business_id', $businessId)->with('supplier')->orderBy('id')->get();
        $included = [];
        $excluded = [];
        foreach ($products as $product) {
            $rows = $this->dailySales->simulatedForProduct($businessId, (int) $product->id, $testStart->copy()->subDays(56), $asOf->copy()->subDay());
            $records = [];
            foreach ($rows as $row) {
                $date = $row->date instanceof Carbon ? $row->date->toDateString() : (string) $row->date;
                $records[$date] = ['qty' => (int) $row->qty_sold, 'stockout' => (bool) $row->stockout_flag];
            }
            if (count($records) < 56 + $testDays) {
                $excluded[] = ['product_id' => $product->id, 'name' => $product->name, 'reason' => 'Data kurang dari 56 hari latih + periode uji.'];

                continue;
            }
            $included[] = $this->evaluateProduct($product, $records, $testStart, $testDays);
        }

        $models = ['moving_average', 'exp_smoothing', 'seasonal_naive', 'simple_rule'];
        $totals = [];
        foreach (['adaptive', 'naive', 'simple_average'] as $kind) {
            $totals[$kind] = ['abs' => 0.0, 'actual' => 0.0, 'count' => 0];
        }
        $betterNaive = $betterSimple = 0;
        $distribution = array_fill_keys($models, 0);
        $policyTotals = array_fill_keys(['fixed_threshold', 'adaptive_threshold', 'fixed_matched'], [
            'stockout_days' => 0,
            'stockout_events' => 0,
            'orders' => 0,
            'unmet_units' => 0,
            'warning_gap_sum' => 0.0,
            'warning_gap_count' => 0,
            '_end_stock_sum' => 0.0,
            '_end_stock_days' => 0,
        ]);
        foreach ($included as $result) {
            $distribution[$result['selected_model']]++;
            if ($result['accuracy']['adaptive']['mae'] !== null && $result['accuracy']['adaptive']['mae'] < $result['accuracy']['naive']['mae']) {
                $betterNaive++;
            }
            if ($result['accuracy']['adaptive']['mae'] !== null && $result['accuracy']['adaptive']['mae'] < $result['accuracy']['simple_average']['mae']) {
                $betterSimple++;
            }
            foreach ($totals as $kind => $_) {
                $metric = $result['accuracy'][$kind];
                $totals[$kind]['abs'] += $metric['absolute_error'];
                $totals[$kind]['actual'] += $metric['actual_sum'];
                $totals[$kind]['count'] += $metric['count'];
            }
            foreach ($result['policy'] as $name => $metric) {
                foreach ($metric as $key => $value) {
                    if (in_array($key, ['average_warning_gap_days', 'avg_end_stock'], true)) {
                        continue;
                    }
                    $policyTotals[$name][$key] = ($policyTotals[$name][$key] ?? 0) + $value;
                }
                $policyTotals[$name]['_end_stock_sum'] = ($policyTotals[$name]['_end_stock_sum'] ?? 0) + $metric['avg_end_stock'] * $testDays;
                $policyTotals[$name]['_end_stock_days'] = ($policyTotals[$name]['_end_stock_days'] ?? 0) + $testDays;
            }
        }
        $aggregateAccuracy = [];
        foreach ($totals as $kind => $sum) {
            $aggregateAccuracy[$kind] = ['mae' => $sum['count'] ? round($sum['abs'] / $sum['count'], 4) : null, 'wape' => $sum['actual'] > 0 ? round($sum['abs'] / $sum['actual'], 4) : null, 'observations' => $sum['count']];
        }
        foreach ($policyTotals as &$policy) {
            $policy['average_warning_gap_days'] = ($policy['warning_gap_count'] ?? 0) > 0 ? round($policy['warning_gap_sum'] / $policy['warning_gap_count'], 2) : null;
            $policy['avg_end_stock'] = ($policy['_end_stock_days'] ?? 0) > 0 ? round($policy['_end_stock_sum'] / $policy['_end_stock_days'], 2) : 0;
            unset($policy['warning_gap_sum'], $policy['warning_gap_count']);
            unset($policy['_end_stock_sum'], $policy['_end_stock_days']);
        }
        unset($policy);

        return [
            'parameters' => ['business_id' => $businessId, 'test_days' => $testDays, 'training_days' => 56, 'origin_step_days' => 7, 'forecast_days' => 7, 'as_of_date' => $asOf->toDateString()],
            'excluded_products' => $excluded,
            'products' => $included,
            'aggregate' => ['accuracy' => $aggregateAccuracy, 'adaptive_better_than_naive_products' => $betterNaive, 'adaptive_better_than_simple_average_products' => $betterSimple, 'selected_models' => $distribution, 'policies' => $policyTotals],
            'limitations' => [
                'Data yang dievaluasi berasal dari simulasi.',
                'Permintaan pada hari stockout diimputasi dari rata-rata tujuh hari non-stockout sebelumnya.',
                'Setiap kebijakan memakai satu stok awal yang dihitung dari rata-rata latih dan simulasi stok berlanjut sepanjang periode uji.',
                'fixed_matched adalah kontrol dengan ambang tetap yang dicocokkan ke rata-rata reorder point adaptif selama periode uji.',
                'Simulasi menggunakan satu seed data yang tersedia; hasil dapat berbeda pada seed lain.',
            ],
        ];
    }

    private function evaluateProduct(Product $product, array $records, Carbon $testStart, int $testDays): array
    {
        $scores = [];
        foreach (['adaptive', 'naive', 'simple_average'] as $kind) {
            $scores[$kind] = ['absolute_error' => 0.0, 'actual_sum' => 0.0, 'count' => 0];
        }
        $lead = (int) ($product->supplier?->lead_time_days ?: config('kulak.default_lead_time_days', 3));
        $cover = (int) ($product->target_cover_days ?: config('kulak.default_target_cover_days', 7));
        $training = array_filter($records, fn ($date) => $date < $testStart->toDateString(), ARRAY_FILTER_USE_KEY);
        $trainingValues = array_map(fn ($r) => $r['qty'], array_filter($training, fn ($r) => ! $r['stockout']));
        $trainingMean = $trainingValues ? array_sum($trainingValues) / count($trainingValues) : 0.0;
        $initialStock = (int) ceil($trainingMean * ($lead + $cover));
        $origins = [];
        for ($offset = 0; $offset < $testDays; $offset += 7) {
            $origins[] = $testStart->copy()->addDays($offset);
        }
        $originData = [];
        foreach ($origins as $origin) {
            $trained = array_filter($records, fn ($date) => $date < $origin->toDateString(), ARRAY_FILTER_USE_KEY);
            $values = array_map(fn ($r) => $r['qty'], array_filter($trained, fn ($r) => ! $r['stockout']));
            $average = $values ? array_sum($values) / count($values) : 0.0;
            $calculation = $this->forecast->calculate($product, $origin);
            $prediction = $calculation['prediction'];
            $naive = 0.0;
            foreach ($trained as $record) {
                $naive = (float) $record['qty'];
            }
            $originData[] = ['origin' => $origin, 'average' => $average, 'calculation' => $calculation, 'naive' => $naive];
            for ($day = 0; $day < min(7, $testDays - $origin->diffInDays($testStart)); $day++) {
                $date = $origin->copy()->addDays($day)->toDateString();
                $actual = $records[$date] ?? null;
                if (! $actual || $actual['stockout']) {
                    continue;
                }
                foreach (['adaptive' => (float) $calculation['forecast'][$day], 'naive' => $naive, 'simple_average' => $average] as $kind => $predicted) {
                    $scores[$kind]['absolute_error'] += abs($predicted - $actual['qty']);
                    $scores[$kind]['actual_sum'] += $actual['qty'];
                    $scores[$kind]['count']++;
                }
            }
        }
        $meanReorder = $originData ? array_sum(array_map(fn ($row) => (int) $row['calculation']['prediction']['reorder_point'], $originData)) / count($originData) : 0;
        $thresholds = ['fixed_threshold' => (int) $product->min_stock, 'adaptive_threshold' => null, 'fixed_matched' => (int) round($meanReorder)];
        $policyStats = [];
        foreach ($thresholds as $name => $_) {
            $policyStats[$name] = ['stockout_days' => 0, 'stockout_events' => 0, 'orders' => 0, 'warning_gap_sum' => 0.0, 'warning_gap_count' => 0, 'end_stock_sum' => 0, 'unmet_units' => 0];
        }
        $states = [];
        foreach ($thresholds as $name => $_) {
            $states[$name] = ['stock' => $initialStock, 'arrival' => null, 'open' => false, 'in_event' => false];
        }
        for ($offset = 0; $offset < $testDays; $offset++) {
            $originIndex = min((int) floor($offset / 7), count($originData) - 1);
            $originRow = $originData[$originIndex];
            $origin = $originRow['origin'];
            $date = $testStart->copy()->addDays($offset)->toDateString();
            $raw = $records[$date] ?? ['qty' => 0, 'stockout' => false];
            $demand = $raw['stockout'] ? $this->imputedDemand($records, $date) : $raw['qty'];
            $orderQty = (int) ceil($originRow['average'] * $cover);
            foreach ($states as $name => &$state) {
                if ($state['arrival'] === $offset) {
                    $state['stock'] += $state['order_qty'];
                    $state['arrival'] = null;
                    $state['open'] = false;
                }
                $threshold = $name === 'adaptive_threshold' ? (int) $originRow['calculation']['prediction']['reorder_point'] : $thresholds[$name];
                if (! $state['open'] && $state['stock'] <= $threshold && $orderQty > 0) {
                    $policyStats[$name]['orders']++;
                    $state['open'] = true;
                    $state['arrival'] = $offset + $lead;
                    $state['order_qty'] = $orderQty;
                    $policyStats[$name]['warning_gap_sum'] += $originRow['average'] > 0 ? max(0, $state['stock'] / $originRow['average']) : 0;
                    $policyStats[$name]['warning_gap_count']++;
                }
                $sold = min($state['stock'], $demand);
                $unmet = max(0, $demand - $sold);
                if ($unmet > 0) {
                    $policyStats[$name]['stockout_days']++;
                    $policyStats[$name]['unmet_units'] += $unmet;
                    if (! $state['in_event']) {
                        $policyStats[$name]['stockout_events']++;
                    }
                    $state['in_event'] = true;
                } else {
                    $state['in_event'] = false;
                }
                $state['stock'] -= $sold;
                $policyStats[$name]['end_stock_sum'] += $state['stock'];
            }
            unset($state);
        }
        $accuracy = [];
        foreach ($scores as $name => $score) {
            $accuracy[$name] = ['mae' => $score['count'] ? round($score['absolute_error'] / $score['count'], 4) : null, 'wape' => $score['actual_sum'] > 0 ? round($score['absolute_error'] / $score['actual_sum'], 4) : null, 'absolute_error' => $score['absolute_error'], 'actual_sum' => $score['actual_sum'], 'count' => $score['count']];
        }
        foreach ($policyStats as &$stat) {
            $stat['avg_end_stock'] = round($stat['end_stock_sum'] / max(1, $testDays), 2);
            $stat['average_warning_gap_days'] = $stat['warning_gap_count'] ? round($stat['warning_gap_sum'] / $stat['warning_gap_count'], 2) : null;
            unset($stat['end_stock_sum']);
        }
        unset($stat);
        $last = $originData ? end($originData) : null;
        $selectedModel = $last['calculation']['prediction']['model'] ?? 'none';
        $distribution = [];
        foreach ($originData as $row) {
            $model = $row['calculation']['prediction']['model'];
            $distribution[$model] = ($distribution[$model] ?? 0) + 1;
        }

        return ['product' => ['id' => $product->id, 'name' => $product->name], 'lead_time_days' => $lead, 'cover_days' => $cover, 'initial_stock' => $initialStock, 'min_stock' => (int) $product->min_stock, 'mean_reorder_point' => round($meanReorder, 2), 'selected_model' => $selectedModel, 'model_distribution' => $distribution, 'accuracy' => $accuracy, 'policy' => $policyStats];
    }

    private function imputedDemand(array $records, string $date): float
    {
        $windowStart = Carbon::parse($date, 'Asia/Jakarta')->subDays(56)->toDateString();
        $training = [];
        foreach ($records as $recordDate => $record) {
            if ($recordDate >= $windowStart && $recordDate < $date && ! $record['stockout']) {
                $training[] = max(0, $record['qty']);
            }
        }
        sort($training, SORT_NUMERIC);
        $cap = $training === [] ? 0.0 : (float) $training[max(0, (int) ceil(0.95 * count($training)) - 1)];
        $previous = [];
        for ($offset = 1; $offset <= 7; $offset++) {
            $prior = Carbon::parse($date, 'Asia/Jakarta')->subDays($offset)->toDateString();
            if (isset($records[$prior]) && ! $records[$prior]['stockout']) {
                $previous[] = min($cap, max(0, $records[$prior]['qty']));
            }
        }

        return $previous ? array_sum($previous) / count($previous) : 0.0;
    }
}
