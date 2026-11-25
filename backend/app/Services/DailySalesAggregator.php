<?php

namespace App\Services;

use App\Models\Product;
use App\Repositories\ProductDailySaleRepository;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class DailySalesAggregator
{
    public function __construct(private ProductDailySaleRepository $dailySales) {}

    public function aggregate(int $businessId, Carbon $date): int
    {
        $day = $date->copy()->timezone('Asia/Jakarta')->startOfDay();
        $dateString = $day->toDateString();
        $start = $day->copy()->utc();
        $end = $day->copy()->endOfDay()->utc();

        $products = Product::where('business_id', $businessId)
            ->where('is_active', true)
            ->whereNotNull('first_stocked_at')
            ->where('first_stocked_at', '<=', $end)
            ->orderBy('id')->get(['id', 'business_id']);

        $returns = DB::table('sale_return_items')
            ->where('business_id', $businessId)
            ->selectRaw('sale_item_id, SUM(qty) as returned_qty, SUM(amount) as returned_amount')
            ->groupBy('sale_item_id');

        $sales = DB::table('sale_items as si')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->leftJoinSub($returns, 'sri', fn ($join) => $join->on('sri.sale_item_id', '=', 'si.id'))
            ->where('si.business_id', $businessId)->where('s.business_id', $businessId)
            ->where('s.status', 'completed')->whereBetween('s.completed_at', [$start, $end])
            ->groupBy('si.product_id')
            ->selectRaw('si.product_id, SUM(si.qty) as sold_qty, SUM(si.price * si.qty - si.discount) as gross_revenue, SUM(COALESCE(sri.returned_qty, 0)) as returned_qty, SUM(COALESCE(sri.returned_amount, 0)) as returned_amount')
            ->get()->keyBy('product_id');

        $movementDay = DB::table('stock_movements')
            ->where('business_id', $businessId)->whereBetween('created_at', [$start, $end])
            ->selectRaw('product_id, MAX(CASE WHEN stock_after = 0 THEN 1 ELSE 0 END) as hit_zero')
            ->groupBy('product_id')->get()->keyBy('product_id');

        $lastMovement = DB::table('stock_movements')->where('business_id', $businessId)
            ->where('created_at', '<=', $end)->orderByDesc('created_at')->orderByDesc('id')
            ->get(['product_id', 'stock_after'])->unique('product_id')->keyBy('product_id');

        $rows = [];
        foreach ($products as $product) {
            $sale = $sales->get($product->id);
            $dayMovement = $movementDay->get($product->id);
            $ending = $lastMovement->get($product->id);
            $rows[] = [
                'business_id' => $businessId,
                'product_id' => $product->id,
                'date' => $dateString,
                'qty_sold' => max(0, (int) ($sale->sold_qty ?? 0) - (int) ($sale->returned_qty ?? 0)),
                'revenue' => max(0, (int) ($sale->gross_revenue ?? 0) - (int) ($sale->returned_amount ?? 0)),
                'stockout_flag' => (bool) ($dayMovement->hit_zero ?? false) || (int) ($ending->stock_after ?? -1) === 0,
                'is_simulated' => false,
            ];
        }

        $written = 0;
        foreach ($rows as $row) {
            $written += $this->dailySales->upsertRealIfNotSimulated($row) ? 1 : 0;
        }

        return $written;
    }
}
