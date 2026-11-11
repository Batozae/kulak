<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class StockMovementResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'          => $this->id,
            'product'     => $this->product ? ['id' => $this->product->id, 'name' => $this->product->name, 'unit' => $this->product->unit] : null,
            'type'        => $this->type,
            'qty_change'  => $this->qty_change,
            'unit_cost'   => $this->unit_cost,
            'stock_after' => $this->stock_after,
            'reason'      => $this->reason,
            'ref_type'    => $this->ref_type ? class_basename($this->ref_type) : null,
            'ref_id'      => $this->ref_id,
            'user'        => $this->user ? ['id' => $this->user->id, 'name' => $this->user->name] : null,
            'created_at'  => $this->created_at?->toISOString(),
        ];
    }
}
