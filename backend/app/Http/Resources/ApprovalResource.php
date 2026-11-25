<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ApprovalResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $payload = (array) $this->payload;
        $sale = $this->relationLoaded('subject') ? $this->subject : null;
        $saleItems = $sale ? $sale->items->keyBy('id') : collect();

        return [
            'id' => $this->id,
            'type' => $this->type?->value ?? $this->type,
            'status' => $this->status?->value ?? $this->status,
            'reason' => $payload['reason'] ?? null,
            'requested_by' => $this->requester ? [
                'id' => $this->requester->id,
                'name' => $this->requester->name,
            ] : null,
            'sale_id' => $sale?->id ?? $this->subject_id,
            'invoice_no' => $sale?->invoice_no,
            'items' => collect($payload['items'] ?? [])->map(function (array $item) use ($saleItems) {
                $saleItem = $saleItems->get((int) ($item['sale_item_id'] ?? 0));

                return [
                    'name' => $saleItem?->name_snapshot,
                    'qty' => (int) ($item['qty'] ?? 0),
                    'amount' => (int) ($item['amount'] ?? 0),
                ];
            })->values(),
            'refund_amount' => (int) ($payload['refund_amount'] ?? 0),
            'refund_method' => $payload['refund_method'] ?? null,
            'note' => $this->note,
            'decided_by' => $this->decider ? [
                'id' => $this->decider->id,
                'name' => $this->decider->name,
            ] : null,
            'decided_at' => $this->decided_at?->toISOString(),
        ];
    }
}
