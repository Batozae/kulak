<?php

namespace App\Repositories;

use App\Models\ApprovalRequest;
use App\Models\Sale;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

class ApprovalRequestRepository
{
    public function findForUpdate(int $id, int $businessId): ?ApprovalRequest
    {
        return ApprovalRequest::where('business_id', $businessId)->whereKey($id)->lockForUpdate()->first();
    }

    public function pendingForSale(Sale $sale): bool
    {
        return ApprovalRequest::where('business_id', $sale->business_id)
            ->where('subject_type', Sale::class)->where('subject_id', $sale->id)
            ->where('status', 'pending')->exists();
    }

    public function create(array $attributes): ApprovalRequest
    {
        return ApprovalRequest::create($attributes);
    }

    public function pendingForBusiness(int $businessId): Collection
    {
        return ApprovalRequest::where('business_id', $businessId)
            ->where('status', 'pending')->with(['requester', 'subject'])->orderBy('id')->get();
    }

    public function paginateForBusiness(int $businessId, ?string $status, int $perPage = 15): LengthAwarePaginator
    {
        $query = ApprovalRequest::where('business_id', $businessId)
            ->with(['requester', 'decider', 'subject']);
        if ($status !== null && $status !== '') {
            $query->where('status', $status);
        }

        return $query->orderByDesc('id')->paginate($perPage);
    }
}
