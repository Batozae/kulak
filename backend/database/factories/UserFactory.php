<?php

namespace Database\Factories;

use App\Enums\UserRole;
use App\Models\Business;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/** @extends Factory<User> */
class UserFactory extends Factory
{
    protected static ?string $password;

    public function definition(): array
    {
        return [
            'name'            => fake()->name(),
            'email'           => fake()->unique()->safeEmail(),
            'username'        => null,
            'email_verified_at' => now(),
            'password'        => static::$password ??= Hash::make('password'),
            'remember_token'  => Str::random(10),
            'business_id'     => Business::factory(),
            'role'            => UserRole::Owner,
            'is_active'       => true,
            'must_change_pin' => false,
            'pin'             => null,
        ];
    }

    public function unverified(): static
    {
        return $this->state(fn (array $attributes) => [
            'email_verified_at' => null,
        ]);
    }

    public function cashier(): static
    {
        return $this->state(fn () => [
            'role'            => UserRole::Cashier,
            'email'           => null,
            'username'        => fake()->unique()->userName(),
            'pin'             => Hash::make('123456'),
            'must_change_pin' => true,
        ]);
    }

    public function inactive(): static
    {
        return $this->state(fn () => ['is_active' => false]);
    }
}
