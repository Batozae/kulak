<?php

namespace App\Repositories;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Database\Eloquent\Collection;

class UserRepository
{
    public function findByEmail(string $email): ?User
    {
        return User::where('email', $email)->first();
    }

    public function findByUsername(string $username): ?User
    {
        return User::where('username', $username)->first();
    }

    public function findCashierInBusiness(int $cashierId, int $businessId): ?User
    {
        return User::where('id', $cashierId)
            ->where('business_id', $businessId)
            ->where('role', UserRole::Cashier)
            ->first();
    }

    public function getCashiersForBusiness(int $businessId): Collection
    {
        return User::where('business_id', $businessId)
            ->where('role', UserRole::Cashier)
            ->get();
    }
}
