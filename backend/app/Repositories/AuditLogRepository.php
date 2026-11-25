<?php

namespace App\Repositories;

use App\Models\AuditLog;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class AuditLogRepository
{
    public function paginate(
        int $businessId,
        array $filters,
        Carbon $startUtc,
        Carbon $endUtc,
        int $perPage = 20
    ): LengthAwarePaginator {
        $query = AuditLog::where('business_id', $businessId)
            ->whereBetween('created_at', [$startUtc, $endUtc])
            ->with('user');

        if (! empty($filters['action'])) {
            $query->where('action', $filters['action']);
        }

        if (! empty($filters['user_id'])) {
            $query->where('user_id', $filters['user_id']);
        }

        return $query->orderByDesc('id')->paginate($perPage);
    }
}
