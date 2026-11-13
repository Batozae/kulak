<?php

namespace App\Repositories;

use App\Models\RestockPrediction;
use App\Models\ForecastBacktest;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

class RestockPredictionRepository
{
    public function forBusiness(int $businessId)
    {
        return RestockPrediction::where('business_id', $businessId)->orderByDesc('computed_on')->get();
    }

    public function create(array $attributes): RestockPrediction
    {
        return RestockPrediction::create($attributes);
    }

    public function paginateLatest(int $businessId, array $filters, int $perPage = 20): LengthAwarePaginator
    {
        $latest = RestockPrediction::query()->where('business_id', $businessId)
            ->select('product_id')->selectRaw('MAX(computed_on) as latest_on')->groupBy('product_id');

        $query = RestockPrediction::query()->joinSub($latest, 'latest_predictions', function ($join) {
            $join->on('latest_predictions.product_id', '=', 'restock_predictions.product_id')
                ->on('latest_predictions.latest_on', '=', 'restock_predictions.computed_on');
        })->where('restock_predictions.business_id', $businessId)
            ->whereHas('product', fn ($product) => $product->where('business_id', $businessId))
            ->select('restock_predictions.*')->with(['product.supplier:id,name']);

        if (!empty($filters['supplier_id'])) {
            $query->whereHas('product', fn ($product) => $product->where('supplier_id', $filters['supplier_id']));
        }
        if (($filters['needs_restock'] ?? null) === '1' || ($filters['needs_restock'] ?? null) === 1) {
            $query->whereColumn('products.stock_qty', '<=', 'restock_predictions.reorder_point');
        } elseif (($filters['needs_restock'] ?? null) === '0' || ($filters['needs_restock'] ?? null) === 0) {
            $query->whereColumn('products.stock_qty', '>', 'restock_predictions.reorder_point');
        }
        if (array_key_exists('abc_product_ids', $filters)) {
            if ($filters['abc_product_ids'] === []) {
                $query->whereRaw('1 = 0');
            } else {
                $query->whereIn('products.id', $filters['abc_product_ids']);
            }
        }

        $query->join('products', function ($join) use ($businessId) {
            $join->on('products.id', '=', 'restock_predictions.product_id')
                ->where('products.business_id', '=', $businessId);
        })
            ->orderByRaw('CASE WHEN products.stock_qty <= restock_predictions.reorder_point THEN 0 ELSE 1 END')
            ->orderBy('products.name');

        return $query->paginate($perPage);
    }

    public function latestForProduct(int $businessId, int $productId): ?RestockPrediction
    {
        return RestockPrediction::where('business_id', $businessId)->where('product_id', $productId)
            ->whereHas('product', fn ($product) => $product->where('business_id', $businessId))
            ->with(['product.supplier:id,name'])
            ->orderByDesc('computed_on')->first();
    }

    public function upsert(array $attributes): RestockPrediction
    {
        return RestockPrediction::updateOrCreate(
            ['business_id' => $attributes['business_id'], 'product_id' => $attributes['product_id'], 'computed_on' => $attributes['computed_on']],
            $attributes,
        );
    }

    public function latestDraftCandidates(int $businessId, array $filters = []): Collection
    {
        $latest = RestockPrediction::query()->where('business_id', $businessId)
            ->select('product_id')->selectRaw('MAX(computed_on) as latest_on')->groupBy('product_id');
        $query = RestockPrediction::query()
            ->joinSub($latest, 'latest_predictions', function ($join) {
                $join->on('latest_predictions.product_id', '=', 'restock_predictions.product_id')
                    ->on('latest_predictions.latest_on', '=', 'restock_predictions.computed_on');
            })
            ->join('products', function ($join) use ($businessId) {
                $join->on('products.id', '=', 'restock_predictions.product_id')
                    ->where('products.business_id', '=', $businessId);
            })
            ->where('restock_predictions.business_id', $businessId)
            ->whereColumn('products.stock_qty', '<=', 'restock_predictions.reorder_point')
            ->where('restock_predictions.suggested_qty', '>', 0)
            ->where('products.is_active', true)
            ->select('restock_predictions.*')->with('product.supplier:id,name');

        if (!empty($filters['supplier_id'])) {
            $query->where('products.supplier_id', $filters['supplier_id']);
        }
        if (array_key_exists('product_ids', $filters) && $filters['product_ids'] === []) {
            return new Collection();
        }
        if (!empty($filters['product_ids'])) {
            $query->whereIn('products.id', $filters['product_ids']);
        }

        return $query->orderBy('products.supplier_id')->orderBy('products.id')->get();
    }

    public function needsRestockCount(int $businessId): int
    {
        $latest = RestockPrediction::query()->where('business_id', $businessId)
            ->select('product_id')->selectRaw('MAX(computed_on) as latest_on')->groupBy('product_id');
        return RestockPrediction::query()->joinSub($latest, 'latest_predictions', function ($join) {
                $join->on('latest_predictions.product_id', '=', 'restock_predictions.product_id')
                    ->on('latest_predictions.latest_on', '=', 'restock_predictions.computed_on');
            })->join('products', function ($join) use ($businessId) {
                $join->on('products.id', '=', 'restock_predictions.product_id')
                    ->where('products.business_id', '=', $businessId);
            })->where('restock_predictions.business_id', $businessId)
            ->whereColumn('products.stock_qty', '<=', 'restock_predictions.reorder_point')
            ->where('products.is_active', true)->count('products.id');
    }

    public function forActualComparison(int $businessId, Carbon $start, Carbon $end, ?int $productId = null): Collection
    {
        $query = RestockPrediction::query()->where('business_id', $businessId)
            ->whereBetween('computed_on', [$start->toDateString(), $end->toDateString()])
            ->whereHas('product', fn ($product) => $product->where('business_id', $businessId))
            ->with('product:id,name');
        if ($productId !== null) {
            $query->where('product_id', $productId);
        }
        return $query->orderBy('computed_on')->orderBy('product_id')->get();
    }

    public function accuracyForBusiness(int $businessId): Collection
    {
        $latest = ForecastBacktest::query()->where('business_id', $businessId)->where('selected', true)
            ->select('product_id')->selectRaw('MAX(computed_on) as latest_on')->groupBy('product_id');

        return ForecastBacktest::query()->joinSub($latest, 'latest_selected', function ($join) {
                $join->on('latest_selected.product_id', '=', 'forecast_backtests.product_id')
                    ->on('latest_selected.latest_on', '=', 'forecast_backtests.computed_on');
            })->leftJoin('restock_predictions', function ($join) use ($businessId) {
                $join->on('restock_predictions.product_id', '=', 'forecast_backtests.product_id')
                    ->on('restock_predictions.computed_on', '=', 'forecast_backtests.computed_on')
                    ->where('restock_predictions.business_id', '=', $businessId);
            })->where('forecast_backtests.business_id', $businessId)
            ->where('forecast_backtests.selected', true)
            ->whereHas('product', fn ($product) => $product->where('business_id', $businessId))
            ->select('forecast_backtests.*', 'restock_predictions.confidence as prediction_confidence')
            ->with('product:id,name')->orderByRaw('CASE WHEN forecast_backtests.wape IS NULL THEN 1 ELSE 0 END')
            ->orderBy('forecast_backtests.wape')->orderBy('forecast_backtests.product_id')->get();
    }
}
