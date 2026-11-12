<?php

namespace App\Services;

use App\Models\Product;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;

class StockLedgerService
{
    public function __construct(
        private NotificationService $notifications
    ) {}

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
        $oldStock = (int) $lockedProduct->stock_qty;
        $newStock = $oldStock + $qtyChange;

// Assignment langsung (melewati $fillable); stock_qty sengaja tidak mass-assignable
        $lockedProduct->stock_qty = $newStock;
        $lockedProduct->save();

        $minStock = (int) $lockedProduct->min_stock;
        if ($minStock > 0 && $oldStock > $minStock && $newStock <= $minStock) {
            $this->notifications->notifyOwners(
                $lockedProduct->business_id,
                'stock.low',
                'Peringatan Stok Menipis',
                "Stok produk {$lockedProduct->name} tersisa {$newStock}.",
                [
                    'product_id' => $lockedProduct->id,
                ]
            );
        }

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
