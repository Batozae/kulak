<?php

namespace App\Http\Resources;

use App\Enums\UserRole;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SaleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        $isOwner = $user && $user->role === UserRole::Owner;

        $data = [
            'id'              => $this->id,
            'invoice_no'      => $this->invoice_no,
            'status'          => $this->status,
            'subtotal'        => $this->subtotal,
            'discount_total'  => $this->discount_total,
            'total'           => $this->total,
            'paid_total'      => $this->paid_total,
            'change_amount'   => $this->change_amount,
            'completed_at'    => $this->completed_at?->toISOString(),
            'idempotency_key' => $this->idempotency_key,
            'customer'        => $this->customer ? [
                'id'    => $this->customer->id,
                'name'  => $this->customer->name,
                'phone' => $this->customer->phone,
            ] : null,
            'promo_id'        => $this->promo_id,
            'items'           => $this->items->map(function ($item) use ($isOwner) {
                $line = [
                    'id'            => $item->id,
                    'product_id'    => $item->product_id,
                    'name_snapshot' => $item->name_snapshot,
                    'qty'           => $item->qty,
                    'price'         => $item->price,
                    'discount'      => $item->discount,
                    'promo_id'      => $item->promo_id,
                ];

                if ($isOwner) {
                    $line['cost_snapshot'] = $item->cost_snapshot;
                }

                return $line;
            }),
            'payments'        => $this->payments->map(fn ($p) => [
                'id'        => $p->id,
                'method'    => $p->method,
                'amount'    => $p->amount,
                'reference' => $p->reference,
            ]),
            'created_at'      => $this->created_at?->toISOString(),
            'updated_at'      => $this->updated_at?->toISOString(),
        ];

        if ($isOwner) {
            $data['cost_total'] = $this->cost_total;
        }

        return $data;
    }
}
