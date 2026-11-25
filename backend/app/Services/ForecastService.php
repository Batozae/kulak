<?php

namespace App\Services;

use App\Models\Product;
use App\Models\RestockPrediction;
use App\Repositories\ForecastBacktestRepository;
use App\Repositories\ProductDailySaleRepository;
use App\Repositories\RestockPredictionRepository;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class ForecastService
{
    private const MODELS = ['moving_average', 'exp_smoothing', 'seasonal_naive'];

    public function __construct(
        private ProductDailySaleRepository $dailySales,
        private RestockPredictionRepository $predictions,
        private ForecastBacktestRepository $backtests,
    ) {}

    public function compute(Product $product, Carbon $asOf): RestockPrediction
    {
        $result = $this->calculate($product, $asOf);
        $attributes = $result['prediction'];

        return DB::transaction(function () use ($product, $attributes, $result) {
            $this->backtests->upsertForProductDate(
                (int) $product->business_id,
                (int) $product->id,
                $attributes['computed_on'],
                $attributes['fallback_used'] ? [] : $result['backtests'],
            );

            return $this->predictions->upsert($attributes);
        });
    }

    public function calculate(Product $product, Carbon $asOf): array
    {
        $asOf = $asOf->copy()->timezone('Asia/Jakarta')->startOfDay();
        $computedOn = $asOf->toDateString();
        $windowStart = $asOf->copy()->subDays(56);
        $records = $this->records($this->dailySales->beforeDate(
            (int) $product->business_id,
            (int) $product->id,
            $windowStart,
            $asOf,
        ));
        $prepared = $this->prepare($records);
        $fallbackUsed = count($prepared['non_stockout']) < 14;

        $backtestRows = [];
        if ($fallbackUsed) {
            $model = 'simple_rule';
            $dailyRate = $this->mean($prepared['non_stockout']);
            $forecast = array_fill(0, 7, $dailyRate);
            $wape = null;
        } else {
            [$backtestRows, $model, $wape] = $this->backtest($records, $windowStart, $asOf);
            $forecast = $this->forecast($model, $prepared['values'], $asOf);
            $dailyRate = $this->mean($forecast);
        }

        $supplierLead = (int) ($product->supplier?->lead_time_days ?? 0);
        $leadTime = $supplierLead > 0
            ? $supplierLead
            : (int) config('kulak.default_lead_time_days', 3);
        $coverDays = (int) ($product->target_cover_days ?? 0);
        if ($coverDays <= 0) {
            $coverDays = (int) config('kulak.default_target_cover_days', 7);
        }
        $sigma = $this->standardDeviation($prepared['non_stockout']);
        $safetyStock = (int) ceil((float) config('kulak.service_level_z', 1.65) * $sigma * sqrt($leadTime));
        $stockQty = (int) $product->stock_qty;
        $reorderPoint = (int) ceil($dailyRate * $leadTime) + $safetyStock;
        $suggestedQty = max(0, (int) ceil($dailyRate * ($leadTime + $coverDays)) + $safetyStock - $stockQty);
        $daysLeft = $dailyRate > 0 ? (int) floor(max(0, $stockQty) / $dailyRate) : null;
        $confidence = 'low';
        if (! $fallbackUsed && $wape !== null) {
            if ($prepared['non_stockout_count'] >= 28 && $wape <= 0.35) {
                $confidence = 'high';
            } elseif ($prepared['non_stockout_count'] >= 14 && $wape <= 0.6) {
                $confidence = 'medium';
            }
        }

        return [
            'prediction' => [
                'business_id' => (int) $product->business_id,
                'product_id' => (int) $product->id,
                'computed_on' => $computedOn,
                'model' => $model,
                'daily_rate' => round($dailyRate, 4),
                'days_left' => $daysLeft,
                'safety_stock' => $safetyStock,
                'reorder_point' => $reorderPoint,
                'suggested_qty' => $suggestedQty,
                'est_cost' => $suggestedQty * (int) $product->avg_cost,
                'confidence' => $confidence,
                'fallback_used' => $fallbackUsed,
            ],
            'backtests' => $backtestRows,
            'forecast' => $forecast,
        ];
    }

    public function computeBusiness(int $businessId, Carbon $asOf): int
    {
        $products = Product::where('business_id', $businessId)->where('is_active', true)
            ->with('supplier:id,lead_time_days')->orderBy('id')->get();
        foreach ($products as $product) {
            $this->compute($product, $asOf);
        }

        return $products->count();
    }

    private function records(iterable $rows): array
    {
        $records = [];
        foreach ($rows as $row) {
            $date = $row->date instanceof Carbon ? $row->date->toDateString() : (string) $row->date;
            $records[$date] = ['qty' => (float) $row->qty_sold, 'stockout' => (bool) $row->stockout_flag];
        }
        ksort($records);

        return $records;
    }

    private function prepare(array $records): array
    {
        $rawValues = [];
        foreach ($records as $date => $record) {
            if (! $record['stockout']) {
                $rawValues[] = max(0.0, (float) $record['qty']);
            }
        }

        $cap = $this->percentile95($rawValues);
        $nonStockout = array_map(fn ($value) => min($cap, $value), $rawValues);
        $overallMean = $this->mean($nonStockout);
        $values = [];
        foreach ($records as $date => $record) {
            if (! $record['stockout']) {
                $values[$date] = min($cap, max(0.0, (float) $record['qty']));

                continue;
            }

            $previous = [];
            for ($offset = 1; $offset <= 7; $offset++) {
                $previousDate = Carbon::parse($date, 'Asia/Jakarta')->subDays($offset)->toDateString();
                if (isset($records[$previousDate]) && ! $records[$previousDate]['stockout']) {
                    $previous[] = min($cap, max(0.0, (float) $records[$previousDate]['qty']));
                }
            }
            $values[$date] = $previous === [] ? $overallMean : $this->mean($previous);
        }

        return [
            'values' => $values,
            'cap' => $cap,
            'non_stockout' => $nonStockout,
            'non_stockout_count' => count($rawValues),
        ];
    }

    private function backtest(array $records, Carbon $windowStart, Carbon $asOf): array
    {
        $errors = array_fill_keys(self::MODELS, ['absolute' => 0.0, 'actual' => 0.0, 'count' => 0]);
        foreach ([28, 21, 14, 7] as $daysBefore) {
            $origin = $asOf->copy()->subDays($daysBefore);
            $training = [];
            foreach ($records as $date => $record) {
                if ($date >= $windowStart->toDateString() && $date < $origin->toDateString()) {
                    $training[$date] = $record;
                }
            }
            if ($training === []) {
                continue;
            }

            $fit = $this->prepare($training);
            foreach (self::MODELS as $model) {
                $predictions = $this->forecast($model, $fit['values'], $origin);
                for ($offset = 0; $offset < 7; $offset++) {
                    $date = $origin->copy()->addDays($offset)->toDateString();
                    $actual = $records[$date] ?? null;
                    if (! $actual || $actual['stockout']) {
                        continue;
                    }
                    $actualQty = min($fit['cap'], max(0.0, (float) $actual['qty']));
                    $error = abs($actualQty - $predictions[$offset]);
                    $errors[$model]['absolute'] += $error;
                    $errors[$model]['actual'] += $actualQty;
                    $errors[$model]['count']++;
                }
            }
        }

        $rows = [];
        foreach (self::MODELS as $model) {
            $entry = $errors[$model];
            $mae = $entry['count'] > 0 ? $entry['absolute'] / $entry['count'] : null;
            $wape = $entry['actual'] > 0
                ? $entry['absolute'] / $entry['actual']
                : ($entry['absolute'] === 0.0 && $entry['count'] > 0 ? 0.0 : null);
            $rows[] = [
                'model' => $model,
                'window_start' => $asOf->copy()->subDays(28)->toDateString(),
                'window_end' => $asOf->copy()->subDay()->toDateString(),
                'mae' => $mae === null ? null : round($mae, 4),
                'wape' => $wape === null ? null : round($wape, 4),
                'selected' => false,
            ];
        }

        $bestIndex = 0;
        foreach ($rows as $index => $row) {
            $current = $row['wape'] ?? INF;
            $best = $rows[$bestIndex]['wape'] ?? INF;
            if ($current < $best) {
                $bestIndex = $index;
            }
        }
        $rows[$bestIndex]['selected'] = true;

        return [$rows, $rows[$bestIndex]['model'], $rows[$bestIndex]['wape']];
    }

    private function forecast(string $model, array $values, Carbon $origin): array
    {
        if ($values === []) {
            return array_fill(0, 7, 0.0);
        }
        $fallback = $this->mean(array_values($values));
        $lastDate = $origin->copy()->subDay()->toDateString();

        if ($model === 'moving_average') {
            $start = $origin->copy()->subDays(7)->toDateString();
            $recent = array_values(array_filter($values, fn ($date) => $date >= $start && $date <= $lastDate, ARRAY_FILTER_USE_KEY));

            return array_fill(0, 7, $this->mean($recent === [] ? [$fallback] : $recent));
        }

        if ($model === 'exp_smoothing') {
            $level = null;
            foreach ($values as $value) {
                $level = $level === null ? $value : 0.3 * $value + 0.7 * $level;
            }

            return array_fill(0, 7, $level ?? $fallback);
        }

        $forecast = [];
        for ($offset = 0; $offset < 7; $offset++) {
            $target = $origin->copy()->addDays($offset);
            $start = $origin->copy()->subDays(28)->toDateString();
            $weekday = $target->dayOfWeekIso;
            $seasonal = [];
            foreach ($values as $date => $value) {
                if ($date >= $start && $date < $origin->toDateString()
                    && Carbon::parse($date, 'Asia/Jakarta')->dayOfWeekIso === $weekday) {
                    $seasonal[] = $value;
                }
            }
            $forecast[] = $this->mean($seasonal === [] ? [$fallback] : $seasonal);
        }

        return $forecast;
    }

    private function percentile95(array $values): float
    {
        if ($values === []) {
            return 0.0;
        }
        sort($values, SORT_NUMERIC);
        $index = max(0, (int) ceil(0.95 * count($values)) - 1);

        return (float) $values[$index];
    }

    private function mean(array $values): float
    {
        return $values === [] ? 0.0 : array_sum($values) / count($values);
    }

    private function standardDeviation(array $values): float
    {
        if ($values === []) {
            return 0.0;
        }
        $mean = $this->mean($values);

        return sqrt(array_sum(array_map(fn ($value) => ($value - $mean) ** 2, $values)) / count($values));
    }
}
