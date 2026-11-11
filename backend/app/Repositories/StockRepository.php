<?php

namespace App\Repositories;

use App\Models\Product;
use App\Models\StockMovement;
use App\Models\StockOpname;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class StockRepository
{
    public function paginateMovements(int $businessId, array $f): LengthAwarePaginator
    {
        $q = StockMovement::where('business_id', $businessId)
            ->with(['product:id,name,unit', 'user:id,name']);

        if (!empty($f['product_id'])) {
            $q->where('product_id', $f['product_id']);
        }
        if (!empty($f['type'])) {
            $q->where('type', $f['type']);
        }
        if (!empty($f['from'])) {
            $q->where('created_at', '>=', Carbon::parse($f['from'], 'Asia/Jakarta')->startOfDay()->utc());
        }
        if (!empty($f['to'])) {
            $q->where('created_at', '<=', Carbon::parse($f['to'], 'Asia/Jakarta')->endOfDay()->utc());
        }

        $perPage = max(1, min((int) ($f['per_page'] ?? 50), 200));

        return $q->orderByDesc('id')->paginate($perPage);
    }

    public function paginateOpnames(int $businessId, int $perPage = 20): LengthAwarePaginator
    {
        return StockOpname::where('business_id', $businessId)
            ->with('user:id,name')->withCount('items')
            ->orderByDesc('id')->paginate($perPage);
    }

    public function findOpname(int $id, int $businessId): ?StockOpname
    {
        return StockOpname::where('id', $id)->where('business_id', $businessId)
            ->with(['user:id,name', 'items.product:id,name,unit'])->withCount('items')->first();
    }

    public function inventorySummary(int $businessId): array
    {
        $agg = Product::where('business_id', $businessId)->where('is_active', true)
            ->selectRaw('COUNT(*) AS products_count,
                COALESCE(SUM(stock_qty * avg_cost), 0) AS total_value,
                COALESCE(SUM(stock_qty <= 0), 0) AS out_of_stock,
                COALESCE(SUM(min_stock > 0 AND stock_qty <= min_stock), 0) AS low_stock')
            ->first();

        $byCategory = DB::table('products')
            ->join('categories', 'categories.id', '=', 'products.category_id')
            ->where('products.business_id', $businessId)->where('products.is_active', true)
            ->groupBy('categories.id', 'categories.name')
            ->orderBy('categories.name')
            ->selectRaw('categories.id, categories.name, COUNT(*) AS products_count,
                COALESCE(SUM(products.stock_qty * products.avg_cost), 0) AS stock_value')
            ->get()
            ->map(fn ($r) => [
                'category_id'    => (int) $r->id,
                'name'           => $r->name,
                'products_count' => (int) $r->products_count,
                'stock_value'    => (int) $r->stock_value,
            ])->all();

        $low = Product::where('business_id', $businessId)->where('is_active', true)
            ->where('min_stock', '>', 0)->whereColumn('stock_qty', '<=', 'min_stock')
            ->orderBy('stock_qty')->limit(50)
            ->get(['id', 'name', 'unit', 'stock_qty', 'min_stock', 'avg_cost', 'first_stocked_at'])
            ->map(fn ($p) => [
                'product_id'       => $p->id,
                'name'             => $p->name,
                'unit'             => $p->unit,
                'stock_qty'        => $p->stock_qty,
                'min_stock'        => $p->min_stock,
                'avg_cost'         => $p->avg_cost,
                'first_stocked_at' => $p->first_stocked_at?->toISOString(),
            ])->all();

        return [
            'products_count'      => (int) $agg->products_count,
            'total_stock_value'   => (int) $agg->total_value,
            'out_of_stock_count'  => (int) $agg->out_of_stock,
            'low_stock_count'     => (int) $agg->low_stock,
            'value_by_category'   => $byCategory,
            'low_stock_products'  => $low,
        ];
    }
}
