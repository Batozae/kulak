<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AttendanceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id'               => $this->id,
            'user'             => $this->user ? [
                'id'   => $this->user->id,
                'name' => $this->user->name,
            ] : null,
            'clock_in'         => $this->clock_in?->toISOString() ?? (string) $this->clock_in,
            'clock_out'        => $this->clock_out?->toISOString() ?? ($this->clock_out ? (string) $this->clock_out : null),
            'duration_minutes' => $this->duration_minutes,
            'note'             => $this->note,
        ];
    }
}
