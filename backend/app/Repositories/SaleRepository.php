<?php

namespace App\Repositories;

use App\Enums\UserRole;
use App\Models\Sale;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class SaleRepository
{
    public function findByIdempotencyKey(int $businessId, string $key): ?Sale
    {
        return Sale::where('business_id', $businessId)
            ->where('idempotency_key', $key)
            ->first();
    }

    public function findInBusiness(int $id, int $businessId): ?Sale
    {
        return Sale::where('id', $id)
            ->where('business_id', $businessId)
            ->first();
    }

    public function paginateForUser(User $user, array $filters, int $perPage = 15): LengthAwarePaginator
    {
        $query = Sale::where('business_id', $user->business_id)
            ->with(['customer', 'items', 'payments', 'cashier']);

        // Visibilitas:
        // Owner melihat semua.
        // Kasir melihat miliknya plus SEMUA yang pending di bisnis.
        if ($user->role === UserRole::Cashier) {
            $query->where(function ($q) use ($user) {
                $q->where('cashier_id', $user->id)
                    ->orWhere('status', 'pending');
            });
        } elseif ($user->role === UserRole::Owner) {
            if (! empty($filters['cashier_id'])) {
                $query->where('cashier_id', $filters['cashier_id']);
            }
        }

        if (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['q'])) {
            $query->where('invoice_no', 'like', "%{$filters['q']}%");
        }

        if (! empty($filters['from'])) {
            $start = Carbon::parse($filters['from'], 'Asia/Jakarta')->startOfDay()->utc();
            $query->where('completed_at', '>=', $start);
        }

        if (! empty($filters['to'])) {
            $end = Carbon::parse($filters['to'], 'Asia/Jakarta')->endOfDay()->utc();
            $query->where('completed_at', '<=', $end);
        }

        return $query->orderByDesc('id')->paginate($perPage);
    }
}
