<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_success_returns_token_and_safe_user_payload(): void
    {
        User::factory()->create([
            'email' => 'a@kulak.test',
            'password' => 'rahasia123',
        ]);

        $this->postJson('/api/login', [
            'email' => 'a@kulak.test',
            'password' => 'rahasia123',
        ])
            ->assertOk()
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'role', 'must_change_pin', 'business']])
            ->assertJsonMissingPath('user.password')
            ->assertJsonMissingPath('user.pin');
    }

    public function test_login_fails_with_wrong_password(): void
    {
        User::factory()->create(['email' => 'a@kulak.test', 'password' => 'rahasia123']);

        $this->postJson('/api/login', ['email' => 'a@kulak.test', 'password' => 'salah'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_inactive_user_cannot_login(): void
    {
        User::factory()->create([
            'email' => 'a@kulak.test',
            'password' => 'rahasia123',
            'is_active' => false,
        ]);

        $this->postJson('/api/login', ['email' => 'a@kulak.test', 'password' => 'rahasia123'])
            ->assertUnprocessable();
    }

    public function test_me_requires_authentication(): void
    {
        $this->getJson('/api/me')->assertUnauthorized();
    }

    public function test_me_returns_current_user(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('data.id', $user->id);
    }
}
