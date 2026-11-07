<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CashierPaySettingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'             => $this->id,
            'user_id'        => $this->user_id,
            'business_id'    => $this->business_id,
            'hourly_rate'    => $this->hourly_rate,
            'commission_pct' => $this->commission_pct,
            'effective_from' => $this->effective_from?->toIso8601String(),
        ];
    }
}
