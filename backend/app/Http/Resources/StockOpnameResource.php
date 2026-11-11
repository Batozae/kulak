<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class StockOpnameResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'          => $this->id,
            'note'        => $this->note,
            'user'        => $this->user ? ['id' => $this->user->id, 'name' => $this->user->name] : null,
            'items_count' => $this->items_count ?? null,
            'items'       => $this->whenLoaded('items', fn () => $this->items->map(fn ($i) => [
                'product_id'   => $i->product_id,
                'product_name' => $i->product?->name,
                'system_qty'   => $i->system_qty,
                'counted_qty'  => $i->counted_qty,
                'diff'         => $i->diff,
                'reason'       => $i->reason,
            ])),
            'created_at'  => $this->created_at?->toISOString(),
        ];
    }
}
