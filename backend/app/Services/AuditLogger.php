<?php

namespace App\Services;

use App\Models\AuditLog;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Auth;

class AuditLogger
{
    /**
     * Catat audit log. Tidak menyimpan pin/password/hash/temp_pin.
     */
    public function log(
        string $action,
        ?Model $subject = null,
        ?array $before = null,
        ?array $after = null,
    ): void {
        $user = Auth::user();

        AuditLog::create([
            'business_id'  => $user->business_id,
            'user_id'      => $user?->id,
            'action'       => $action,
            'subject_type' => $subject ? get_class($subject) : null,
            'subject_id'   => $subject?->getKey(),
            'before'       => $before ? $this->sanitize($before) : null,
            'after'        => $after ? $this->sanitize($after) : null,
        ]);
    }

    /** Hapus field sensitif sebelum disimpan. */
    private function sanitize(array $data): array
    {
        $forbidden = ['pin', 'password', 'code_hash', 'temp_pin', 'password_hash'];

        return array_diff_key($data, array_flip($forbidden));
    }
}
