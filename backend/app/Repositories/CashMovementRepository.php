<?php

namespace App\Repositories;

use App\Models\CashMovement;
use Illuminate\Database\Eloquent\Collection;

class CashMovementRepository
{
    public function getForShift(int $shiftId, int $businessId): Collection
    {
        return CashMovement::where('shift_id', $shiftId)
            ->where('business_id', $businessId)
            ->orderBy('id')
            ->get();
    }
}
