<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SaleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $role = $request->user()?->role;
        $isOwner = ($role?->value ?? $role) === 'owner';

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
                return [
                    'id'            => $item->id,
                    'product_id'    => $item->product_id,
                    'name_snapshot' => $item->name_snapshot,
                    'qty'           => $item->qty,
                    'price'         => $item->price,
                    'discount'      => $item->discount,
                    'promo_id'      => $item->promo_id,
                    ...($isOwner ? ['cost_snapshot' => $item->cost_snapshot] : []),
                ];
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

        $requestModel = $this->relationLoaded('approvalRequests')
            ? $this->approvalRequests->sortByDesc('id')->first()
            : $this->approvalRequests()->latest('id')->first();
        $payload = $requestModel?->payload ?? [];
        $data['return_request'] = $requestModel ? [
            'type'   => $requestModel->type?->value ?? $requestModel->type,
            'status' => $requestModel->status?->value ?? $requestModel->status,
            'reason' => $payload['reason'] ?? null,
            'note'   => $requestModel->note,
        ] : null;

        $returnModels = $this->returns;
        $data['returns'] = $returnModels
            ? $returnModels->map(fn ($return) => [
                'type'          => $return->type?->value ?? $return->type,
                'refund_amount' => $return->refund_amount,
                'refund_method' => $return->refund_method,
            ])->values()
            : [];

        if ($isOwner) {
            $data['cost_total'] = $this->cost_total;
        }

        return $data;
    }
}
