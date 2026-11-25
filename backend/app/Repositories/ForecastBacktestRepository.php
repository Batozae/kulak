<?php

namespace App\Repositories;

use App\Models\ForecastBacktest;
use Illuminate\Database\Eloquent\Collection;

class ForecastBacktestRepository
{
    public function forBusiness(int $businessId)
    {
        return ForecastBacktest::where('business_id', $businessId)->orderByDesc('computed_on')->get();
    }

    public function create(array $attributes): ForecastBacktest
    {
        return ForecastBacktest::create($attributes);
    }

    public function upsertForProductDate(int $businessId, int $productId, string $computedOn, array $rows): void
    {
        if ($rows === []) {
            ForecastBacktest::where('business_id', $businessId)->where('product_id', $productId)
                ->whereDate('computed_on', $computedOn)->delete();

            return;
        }

        foreach ($rows as $row) {
            ForecastBacktest::updateOrCreate(
                ['business_id' => $businessId, 'product_id' => $productId, 'computed_on' => $computedOn, 'model' => $row['model']],
                array_merge($row, ['business_id' => $businessId, 'product_id' => $productId, 'computed_on' => $computedOn]),
            );
        }
    }

    public function forProductDate(int $businessId, int $productId, string $computedOn): Collection
    {
        return ForecastBacktest::where('business_id', $businessId)->where('product_id', $productId)
            ->whereDate('computed_on', $computedOn)->orderBy('model')->get();
    }
}
