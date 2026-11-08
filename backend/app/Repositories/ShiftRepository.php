<?php

namespace App\Repositories;

use App\Models\Shift;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

class ShiftRepository
{
    public function findCurrentOpenForUser(int $userId, int $businessId): ?Shift
    {
        return Shift::where('business_id', $businessId)
            ->where('user_id', $userId)
            ->where('status', 'open')
            ->first();
    }

    public function findInBusiness(int $id, int $businessId): ?Shift
    {
        return Shift::where('id', $id)
            ->where('business_id', $businessId)
            ->first();
    }

    public function findForUserInBusiness(int $id, int $userId, int $businessId): ?Shift
    {
        return Shift::where('id', $id)
            ->where('business_id', $businessId)
            ->where('user_id', $userId)
            ->first();
    }

    public function paginateForOwner(int $businessId, array $filters, int $perPage = 15): LengthAwarePaginator
    {
        $query = Shift::where('business_id', $businessId);

        if (!empty($filters['user_id'])) {
            $query->where('user_id', $filters['user_id']);
        }

        if (!empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (!empty($filters['from'])) {
            $start = Carbon::parse($filters['from'], 'Asia/Jakarta')->startOfDay()->utc();
            $query->where('opened_at', '>=', $start);
        }

        if (!empty($filters['to'])) {
            $end = Carbon::parse($filters['to'], 'Asia/Jakarta')->endOfDay()->utc();
            $query->where('opened_at', '<=', $end);
        }

        return $query->orderByDesc('opened_at')->paginate($perPage);
    }

    public function paginateForCashier(int $businessId, int $userId, int $perPage = 15): LengthAwarePaginator
    {
        return Shift::where('business_id', $businessId)
            ->where('user_id', $userId)
            ->orderByDesc('opened_at')
            ->paginate($perPage);
    }
}
