<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PromoResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'           => $this->id,
            'business_id'  => $this->business_id,
            'name'         => $this->name,
            'type'         => $this->type,
            'scope'        => $this->scope,
            'product_id'   => $this->product_id,
            'value'        => $this->value,
            'min_purchase' => $this->min_purchase,
            'starts_at'    => $this->starts_at?->toISOString(),
            'ends_at'      => $this->ends_at?->toISOString(),
            'is_active'    => $this->is_active,
            'created_at'   => $this->created_at?->toISOString(),
            'updated_at'   => $this->updated_at?->toISOString(),
        ];
    }
}
