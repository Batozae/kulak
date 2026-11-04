<?php

namespace App\Services;

use App\Models\User;
use App\Repositories\UserRepository;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthService
{
    public function __construct(private UserRepository $users) {}

    /** @return array{token: string, user: User} */
    public function login(string $email, string $password, string $device): array
    {
        $user = $this->users->findByEmail($email);

        if (! $user || ! $user->is_active || ! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['email' => ['Email atau password salah.']]);
        }

        return [
            'token' => $user->createToken($device)->plainTextToken,
            'user' => $user->load('business'),
        ];
    }
}
