<?php

namespace App\Repositories;

use App\Models\ProductDailySale;
use Carbon\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class ProductDailySaleRepository
{
    public function find(int $businessId, int $productId, string $date): ?ProductDailySale
    {
        return ProductDailySale::where('business_id', $businessId)->where('product_id', $productId)->whereDate('date', $date)->first();
    }

    public function beforeDate(int $businessId, int $productId, Carbon $start, Carbon $asOf): Collection
    {
        return ProductDailySale::where('business_id', $businessId)
            ->where('product_id', $productId)
            ->whereDate('date', '>=', $start->toDateString())
            ->whereDate('date', '<', $asOf->toDateString())
            ->orderBy('date')->get(['date', 'qty_sold', 'stockout_flag']);
    }

    public function latestDaysBefore(int $businessId, int $productId, Carbon $before, int $days = 30): Collection
    {
        $start = $before->copy()->subDays($days);

        return ProductDailySale::where('business_id', $businessId)->where('product_id', $productId)
            ->whereDate('date', '>=', $start->toDateString())->whereDate('date', '<', $before->toDateString())
            ->orderBy('date')->get(['date', 'qty_sold', 'stockout_flag']);
    }

    public function actualsBetween(int $businessId, array $productIds, Carbon $start, Carbon $end): Collection
    {
        if ($productIds === []) {
            return collect();
        }

        return ProductDailySale::where('business_id', $businessId)->whereIn('product_id', $productIds)
            ->whereBetween('date', [$start->toDateString(), $end->toDateString()])
            ->orderBy('date')
            ->get(['product_id', 'date', 'qty_sold', 'stockout_flag']);
    }

    public function simulatedForProduct(int $businessId, int $productId, Carbon $start, Carbon $end): Collection
    {
        return ProductDailySale::where('business_id', $businessId)->where('product_id', $productId)
            ->where('is_simulated', true)->whereBetween('date', [$start->toDateString(), $end->toDateString()])
            ->orderBy('date')->get(['date', 'qty_sold', 'stockout_flag']);
    }

    public function upsertRealIfNotSimulated(array $row): bool
    {
        $existing = $this->find($row['business_id'], $row['product_id'], $row['date']);
        if ($existing?->is_simulated) {
            return false;
        }

        DB::table('product_daily_sales')->updateOrInsert(
            ['business_id' => $row['business_id'], 'product_id' => $row['product_id'], 'date' => $row['date']],
            array_merge($row, ['updated_at' => now(), 'created_at' => $existing?->created_at ?? now()]),
        );

        return true;
    }

    public function upsertSimulated(array $row): void
    {
        $existing = $this->find($row['business_id'], $row['product_id'], $row['date']);
        if ($existing && ! $existing->is_simulated) {
            return;
        }

        DB::table('product_daily_sales')->updateOrInsert(
            ['business_id' => $row['business_id'], 'product_id' => $row['product_id'], 'date' => $row['date']],
            array_merge($row, ['updated_at' => now(), 'created_at' => $existing?->created_at ?? now()]),
        );
    }
}
