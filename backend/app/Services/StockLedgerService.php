<?php

namespace App\Services;

use App\Models\Product;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;

class StockLedgerService
{
    /**
     * Tulis stock_movements, update products.stock_qty, isi stock_after.
     */
    public function record(
        Product $lockedProduct,
        string $type,
        int $qtyChange,
        ?int $unitCost = null,
        ?Model $ref = null,
        ?string $reason = null,
        ?User $user = null
    ): StockMovement {
        $newStock = $lockedProduct->stock_qty + $qtyChange;

// Assignment langsung (melewati $fillable); stock_qty sengaja tidak mass-assignable
        $lockedProduct->stock_qty = $newStock;
        $lockedProduct->save();

        return StockMovement::create([
            'business_id' => $lockedProduct->business_id,
            'product_id'  => $lockedProduct->id,
            'type'        => $type,
            'qty_change'  => $qtyChange,
            'unit_cost'   => $unitCost ?? $lockedProduct->avg_cost,
            'stock_after' => $newStock,
            'ref_type'    => $ref ? get_class($ref) : null,
            'ref_id'      => $ref?->getKey(),
            'reason'      => $reason,
            'user_id'     => $user?->id ?? auth()->id(),
        ]);
    }
}
