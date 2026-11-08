<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CashMovementResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'          => $this->id,
            'business_id' => $this->business_id,
            'shift_id'    => $this->shift_id,
            'type'        => $this->type,
            'amount'      => $this->amount,
            'reason'      => $this->reason,
            'ref_type'    => $this->ref_type,
            'ref_id'      => $this->ref_id,
            'created_at'  => $this->created_at?->toISOString(),
            'updated_at'  => $this->updated_at?->toISOString(),
        ];
    }
}
