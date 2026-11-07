<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\CashierPaySetting;
use App\Models\User;
use App\Repositories\CashierPaySettingRepository;
use App\Repositories\UserRepository;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class CashierService
{
    public function __construct(
        private UserRepository $users,
        private CashierPaySettingRepository $paySettings,
        private AuditLogger $audit,
    ) {}

    public function create(User $owner, array $data): array
    {
        // Pastikan username unik secara global
        if (User::where('username', $data['username'])->exists()) {
            throw ValidationException::withMessages(['username' => ['Username sudah digunakan.']]);
        }

        $tempPin = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $cashier = User::create([
            'business_id'    => $owner->business_id,
            'role'           => UserRole::Cashier,
            'name'           => $data['name'],
            'username'       => $data['username'],
            'email'          => null,
            'password'       => Hash::make(\Illuminate\Support\Str::random(32)),
            'pin'            => Hash::make($tempPin),
            'must_change_pin' => true,
            'is_active'      => true,
        ]);

        return ['cashier' => $cashier, 'temp_pin' => $tempPin];
    }

    public function update(User $cashier, array $data): User
    {
        $wasActive = $cashier->is_active;
        $cashier->update($data);

        // Jika dinonaktifkan, hapus semua token
        if ($wasActive && isset($data['is_active']) && ! $data['is_active']) {
            $cashier->tokens()->delete();
        }

        return $cashier->fresh();
    }

    public function resetPin(User $cashier): string
    {
        $tempPin = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $cashier->update([
            'pin'            => Hash::make($tempPin),
            'must_change_pin' => true,
        ]);

        // Hapus semua token aktif kasir ini
        $cashier->tokens()->delete();

        $this->audit->log('cashier.reset_pin', $cashier);

        return $tempPin;
    }

    public function getCurrentPaySetting(User $cashier): ?CashierPaySetting
    {
        return $this->paySettings->currentForUser($cashier->id);
    }

    public function updatePaySetting(User $cashier, User $owner, array $data): CashierPaySetting
    {
        $before = $this->paySettings->currentForUser($cashier->id);

        $effectiveFrom = isset($data['effective_from'])
            ? \Carbon\Carbon::parse($data['effective_from'])
            : now();

        $newSetting = $this->paySettings->create([
            'business_id'    => $owner->business_id,
            'user_id'        => $cashier->id,
            'hourly_rate'    => $data['hourly_rate'],
            'commission_pct' => $data['commission_pct'],
            'effective_from' => $effectiveFrom,
        ]);

        $this->audit->log(
            'pay_setting.update',
            $newSetting,
            $before ? [
                'hourly_rate'    => $before->hourly_rate,
                'commission_pct' => $before->commission_pct,
                'effective_from' => $before->effective_from?->toIso8601String(),
            ] : null,
            [
                'hourly_rate'    => $newSetting->hourly_rate,
                'commission_pct' => $newSetting->commission_pct,
                'effective_from' => $newSetting->effective_from->toIso8601String(),
            ],
        );

        return $newSetting;
    }
}
