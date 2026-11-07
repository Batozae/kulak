<?php

namespace App\Repositories;

use App\Models\CashierPaySetting;

class CashierPaySettingRepository
{
    /** Baris effective_from <= now terbaru untuk user tertentu. */
    public function currentForUser(int $userId): ?CashierPaySetting
    {
        return CashierPaySetting::where('user_id', $userId)
            ->where('effective_from', '<=', now())
            ->orderByDesc('effective_from')
            ->first();
    }

    public function create(array $data): CashierPaySetting
    {
        return CashierPaySetting::create($data);
    }
}
