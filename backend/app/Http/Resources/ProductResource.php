<?php

namespace App\Http\Resources;

use App\Enums\UserRole;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();

        $imageUrl = null;
        if ($this->image_path) {
            $filename = basename($this->image_path);
            $imageUrl = url("/api/media/products/{$this->business_id}/{$filename}");
        }

        // ProductResource: bila user cashier, HANYA 9 field: id, category_id, barcode, name, sell_price, stock_qty, unit, image_url, is_active.
        if ($user && $user->role === UserRole::Cashier) {
            return [
                'id'          => $this->id,
                'category_id' => $this->category_id,
                'barcode'     => $this->barcode,
                'name'        => $this->name,
                'sell_price'  => $this->sell_price,
                'stock_qty'   => $this->stock_qty,
                'unit'        => $this->unit,
                'image_url'   => $imageUrl,
                'is_active'   => $this->is_active,
            ];
        }

        // Owner: semua field
        return [
            'id'                => $this->id,
            'business_id'       => $this->business_id,
            'category_id'       => $this->category_id,
            'supplier_id'       => $this->supplier_id,
            'barcode'           => $this->barcode,
            'name'              => $this->name,
            'sell_price'        => $this->sell_price,
            'avg_cost'          => $this->avg_cost,
            'stock_qty'         => $this->stock_qty,
            'unit'              => $this->unit,
            'min_stock'         => $this->min_stock,
            'target_cover_days' => $this->target_cover_days,
            'first_stocked_at'  => $this->first_stocked_at?->toISOString(),
            'image_url'         => $imageUrl,
            'is_active'         => $this->is_active,
            'created_at'        => $this->created_at?->toISOString(),
            'updated_at'        => $this->updated_at?->toISOString(),
        ];
    }
}
