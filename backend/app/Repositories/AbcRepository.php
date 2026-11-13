<?php

namespace App\Repositories;

use Carbon\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class AbcRepository
{
    public function revenueByProduct(int $businessId, Carbon $start, Carbon $end): Collection
    {
        $sales = DB::table('product_daily_sales')->where('business_id', $businessId)
            ->whereBetween('date', [$start->toDateString(), $end->toDateString()])
            ->selectRaw('product_id, SUM(revenue) as revenue')->groupBy('product_id');

        return DB::table('products')->leftJoinSub($sales, 'sales_90d', function ($join) {
                $join->on('sales_90d.product_id', '=', 'products.id');
            })->where('products.business_id', $businessId)
            ->select('products.id as product_id', 'products.name')
            ->selectRaw('COALESCE(sales_90d.revenue, 0) as revenue')
            ->orderByDesc('revenue')->orderBy('products.id')->get();
    }
}
