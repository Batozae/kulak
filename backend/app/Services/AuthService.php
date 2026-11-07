<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\User;
use App\Repositories\UserRepository;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthService
{
    public function __construct(private UserRepository $users) {}

    /** @return array{token: string, user: User} */
    public function loginOwner(string $email, string $password, string $device): array
    {
        $user = $this->users->findByEmail($email);

        if (! $user || $user->role !== UserRole::Owner || ! $user->is_active || ! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['email' => ['Email atau password salah.']]);
        }

        return [
            'token' => $user->createToken($device)->plainTextToken,
            'user'  => $user->load('business'),
        ];
    }

    /** @return array{token: string, user: User} */
    public function loginCashier(string $username, string $pin, string $device): array
    {
        $user = $this->users->findByUsername($username);

        if (! $user || $user->role !== UserRole::Cashier || ! $user->is_active || ! Hash::check($pin, $user->pin)) {
            throw ValidationException::withMessages(['username' => ['Username atau PIN salah.']]);
        }

        return [
            'token' => $user->createToken($device)->plainTextToken,
            'user'  => $user->load('business'),
        ];
    }

    /** Lama: tetap untuk kompatibilitas (Fase 1). */
    public function login(string $email, string $password, string $device): array
    {
        return $this->loginOwner($email, $password, $device);
    }
}
