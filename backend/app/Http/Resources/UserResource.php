<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'              => $this->id,
            'business_id'     => $this->business_id,
            'role'            => $this->role->value,
            'name'            => $this->name,
            'email'           => $this->email,
            'username'        => $this->username,
            'is_active'       => $this->is_active,
            'must_change_pin' => $this->must_change_pin,
            'has_pin'         => $this->pin !== null,
        ];
    }
}
