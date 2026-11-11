<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PurchaseInvoiceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'           => $this->id,
            'supplier'     => $this->supplier ? ['id' => $this->supplier->id, 'name' => $this->supplier->name] : null,
            'status'       => $this->status,
            'source'       => $this->source,
            'reference_no' => $this->reference_no,
            'invoice_date' => $this->invoice_date?->toDateString(),
            'received_at'  => $this->received_at?->toISOString(),
            'total'        => $this->total,
            'items_count'  => $this->items_count ?? null,
            'items'        => $this->whenLoaded('items', fn () => $this->items->map(fn ($i) => [
                'id'           => $i->id,
                'product_id'   => $i->product_id,
                'product_name' => $i->product?->name,
                'unit'         => $i->product?->unit,
                'qty'          => $i->qty,
                'unit_cost'    => $i->unit_cost,
                'subtotal'     => $i->qty * $i->unit_cost,
            ])),
            'created_at'   => $this->created_at?->toISOString(),
        ];
    }
}
