<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'role' => $this->role->value,
            'must_change_pin' => $this->must_change_pin,
            'business' => $this->whenLoaded('business', fn () => [
            'id' => $this->business->id,
            'name' => $this->business->name,
            ]),
        ];
    }
}
