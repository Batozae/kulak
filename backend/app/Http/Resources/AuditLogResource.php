<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AuditLogResource extends JsonResource
{
    private array $forbidden = [
        'pin', 'password', 'code_hash', 'temp_pin', 'password_hash',
        'token', 'remember_token', 'plainTextToken'
    ];

    public function toArray(Request $request): array
    {
        return [
            'id'           => $this->id,
            'action'       => $this->action,
            'user'         => $this->user ? [
                'id'   => $this->user->id,
                'name' => $this->user->name,
            ] : null,
            'subject_type' => $this->subject_type,
            'subject_id'   => $this->subject_id,
            'before'       => $this->before ? $this->sanitize($this->before) : null,
            'after'        => $this->after ? $this->sanitize($this->after) : null,
            'created_at'   => $this->created_at?->toISOString() ?? (string) $this->created_at,
        ];
    }

    private function sanitize(array $data): array
    {
        $cleaned = array_diff_key($data, array_flip($this->forbidden));
        foreach ($cleaned as $key => $val) {
            if (is_array($val)) {
                $cleaned[$key] = $this->sanitize($val);
            }
        }
        return $cleaned;
    }
}
