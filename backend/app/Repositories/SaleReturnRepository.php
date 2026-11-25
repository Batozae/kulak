<?php

namespace App\Repositories;

use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SaleReturn;
use Illuminate\Support\Collection;

class SaleReturnRepository
{
    public function existsForSale(Sale $sale): bool
    {
        return SaleReturn::where('business_id', $sale->business_id)->where('sale_id', $sale->id)->exists();
    }

    public function returnedQtyBySaleItem(Sale $sale): Collection
    {
        return SaleReturn::query()->join('sale_return_items', 'sale_return_items.return_id', '=', 'sale_returns.id')
            ->where('sale_returns.business_id', $sale->business_id)->where('sale_returns.sale_id', $sale->id)
            ->selectRaw('sale_return_items.sale_item_id, SUM(sale_return_items.qty) as returned_qty')
            ->groupBy('sale_return_items.sale_item_id')->pluck('returned_qty', 'sale_item_id');
    }

    public function returnedAmountForSale(Sale $sale): int
    {
        return (int) SaleReturn::where('business_id', $sale->business_id)->where('sale_id', $sale->id)->sum('refund_amount');
    }

    public function returnedAmountForItem(SaleItem $item): int
    {
        return (int) SaleReturn::query()->join('sale_return_items', 'sale_return_items.return_id', '=', 'sale_returns.id')
            ->where('sale_returns.business_id', $item->business_id)->where('sale_return_items.sale_item_id', $item->id)
            ->sum('sale_return_items.amount');
    }

    public function create(array $attributes): SaleReturn
    {
        return SaleReturn::create($attributes);
    }
}
