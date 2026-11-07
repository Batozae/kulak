<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\OtpCode;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    // ─── Login owner ───────────────────────────────────────────────────────────

    public function test_login_owner_success_returns_token_and_safe_user(): void
    {
        $user = User::factory()->create([
            'email'    => 'a@kulak.test',
            'password' => Hash::make('rahasia123'),
        ]);

        $this->postJson('/api/login', [
            'email'    => 'a@kulak.test',
            'password' => 'rahasia123',
        ])
            ->assertOk()
            ->assertJsonStructure(['data' => ['token', 'user' => ['id', 'business_id', 'role', 'name', 'email', 'username', 'is_active', 'must_change_pin', 'has_pin']]])
            ->assertJsonMissingPath('data.user.password')
            ->assertJsonMissingPath('data.user.pin');
    }

    public function test_login_owner_fails_with_wrong_password(): void
    {
        User::factory()->create(['email' => 'a@kulak.test', 'password' => Hash::make('rahasia123')]);

        $this->postJson('/api/login', ['email' => 'a@kulak.test', 'password' => 'salah'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_login_owner_rejects_cashier_role(): void
    {
        User::factory()->cashier()->create(['email' => 'k@kulak.test', 'password' => Hash::make('pass')]);

        $this->postJson('/api/login', ['email' => 'k@kulak.test', 'password' => 'pass'])
            ->assertUnprocessable();
    }

    public function test_inactive_owner_cannot_login(): void
    {
        User::factory()->inactive()->create([
            'email'    => 'a@kulak.test',
            'password' => Hash::make('rahasia123'),
        ]);

        $this->postJson('/api/login', ['email' => 'a@kulak.test', 'password' => 'rahasia123'])
            ->assertUnprocessable();
    }

    // ─── Login kasir ───────────────────────────────────────────────────────────

    public function test_login_cashier_success(): void
    {
        $cashier = User::factory()->cashier()->create([
            'username' => 'kasir_test',
            'pin'      => Hash::make('123456'),
            'must_change_pin' => false,
        ]);

        $this->postJson('/api/login/cashier', [
            'username' => 'kasir_test',
            'pin'      => '123456',
        ])
            ->assertOk()
            ->assertJsonStructure(['data' => ['token', 'user']]);
    }

    public function test_login_cashier_generic_error_on_wrong_pin(): void
    {
        User::factory()->cashier()->create([
            'username' => 'kasir_test',
            'pin'      => Hash::make('123456'),
        ]);

        $this->postJson('/api/login/cashier', [
            'username' => 'kasir_test',
            'pin'      => '999999',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('username'); // pesan generik pada field username
    }

    public function test_login_cashier_inactive_rejected(): void
    {
        User::factory()->cashier()->inactive()->create([
            'username' => 'kasir_nonaktif',
            'pin'      => Hash::make('123456'),
        ]);

        $this->postJson('/api/login/cashier', [
            'username' => 'kasir_nonaktif',
            'pin'      => '123456',
        ])->assertUnprocessable();
    }

    public function test_login_cashier_throttle(): void
    {
        User::factory()->cashier()->create([
            'username' => 'kasir_throttle',
            'pin'      => Hash::make('123456'),
        ]);

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/login/cashier', ['username' => 'kasir_throttle', 'pin' => '000000']);
        }

        $this->postJson('/api/login/cashier', ['username' => 'kasir_throttle', 'pin' => '000000'])
            ->assertTooManyRequests();
    }

    // ─── Me ────────────────────────────────────────────────────────────────────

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

    public function test_update_me_changes_name(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->putJson('/api/me', ['name' => 'Nama Baru'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nama Baru');
    }

    // ─── Logout ────────────────────────────────────────────────────────────────

    public function test_logout_deletes_current_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('t')->plainTextToken;

        $this->withHeader('Authorization', 'Bearer ' . $token)
            ->postJson('/api/logout')
            ->assertOk();

        $this->assertDatabaseMissing('personal_access_tokens', [
            'tokenable_id' => $user->id,
        ]);
    }

    // ─── OTP ───────────────────────────────────────────────────────────────────

    public function test_register_sends_otp_and_returns_200(): void
    {
        Mail::fake();

        $this->postJson('/api/register', [
            'business_name'         => 'Toko Baru',
            'name'                  => 'User Baru',
            'email'                 => 'baru@kulak.test',
            'password'              => 'rahasia12',
            'password_confirmation' => 'rahasia12',
        ])->assertOk();

        $this->assertDatabaseHas('otp_codes', ['email' => 'baru@kulak.test']);
        Mail::assertSent(\App\Mail\OtpMail::class);
    }

    public function test_register_rejects_duplicate_email(): void
    {
        User::factory()->create(['email' => 'ada@kulak.test']);

        $this->postJson('/api/register', [
            'business_name'         => 'Toko X',
            'name'                  => 'User X',
            'email'                 => 'ada@kulak.test',
            'password'              => 'rahasia12',
            'password_confirmation' => 'rahasia12',
        ])->assertUnprocessable()->assertJsonValidationErrors('email');
    }

    public function test_verify_otp_success_creates_account(): void
    {
        $business = Business::factory()->create();
        $otp = OtpCode::create([
            'email'      => 'verify@kulak.test',
            'code_hash'  => Hash::make('123456'),
            'payload'    => [
                'business_name' => 'Toko Verify',
                'name'          => 'User Verify',
                'email'         => 'verify@kulak.test',
                'password_hash' => Hash::make('password123'),
            ],
            'expires_at' => now()->addMinutes(5),
        ]);

        $this->postJson('/api/register/verify', [
            'email' => 'verify@kulak.test',
            'code'  => '123456',
        ])
            ->assertCreated()
            ->assertJsonStructure(['data' => ['token', 'user']]);

        $this->assertDatabaseHas('users', ['email' => 'verify@kulak.test']);
    }

    public function test_verify_otp_expired_returns_422(): void
    {
        OtpCode::create([
            'email'      => 'exp@kulak.test',
            'code_hash'  => Hash::make('111111'),
            'payload'    => ['business_name' => 'X', 'name' => 'Y', 'email' => 'exp@kulak.test', 'password_hash' => 'h'],
            'expires_at' => now()->subMinute(),
        ]);

        $this->postJson('/api/register/verify', [
            'email' => 'exp@kulak.test',
            'code'  => '111111',
        ])->assertUnprocessable();
    }

    public function test_verify_otp_max_attempts_returns_422(): void
    {
        OtpCode::create([
            'email'      => 'max@kulak.test',
            'code_hash'  => Hash::make('999999'),
            'payload'    => ['business_name' => 'X', 'name' => 'Y', 'email' => 'max@kulak.test', 'password_hash' => 'h'],
            'expires_at' => now()->addMinutes(5),
            'attempts'   => 5,
        ]);

        $this->postJson('/api/register/verify', [
            'email' => 'max@kulak.test',
            'code'  => '999999',
        ])->assertUnprocessable();
    }

    public function test_verify_otp_used_otp_returns_422(): void
    {
        OtpCode::create([
            'email'      => 'used@kulak.test',
            'code_hash'  => Hash::make('123456'),
            'payload'    => ['business_name' => 'X', 'name' => 'Y', 'email' => 'used@kulak.test', 'password_hash' => 'h'],
            'expires_at' => now()->addMinutes(5),
            'used_at'    => now(),
        ]);

        $this->postJson('/api/register/verify', [
            'email' => 'used@kulak.test',
            'code'  => '123456',
        ])->assertUnprocessable();
    }

    public function test_resend_otp_requires_pending_registration(): void
    {
        $this->postJson('/api/register/resend', ['email' => 'nonexist@kulak.test'])
            ->assertUnprocessable();
    }

    public function test_resend_otp_sends_new_code(): void
    {
        Mail::fake();

        $oldOtp = OtpCode::create([
            'email'      => 'resend@kulak.test',
            'code_hash'  => Hash::make('123456'),
            'payload'    => ['business_name' => 'X', 'name' => 'Y', 'email' => 'resend@kulak.test', 'password_hash' => 'h'],
            'expires_at' => now()->addMinutes(5),
        ]);

        $this->postJson('/api/register/resend', ['email' => 'resend@kulak.test'])
            ->assertOk();

        Mail::assertSent(\App\Mail\OtpMail::class);

        // Tepat 1 baris otp_codes untuk email tersebut yang used_at null dan belum kedaluwarsa
        $this->assertSame(
            1,
            OtpCode::where('email', 'resend@kulak.test')
                ->whereNull('used_at')
                ->where('expires_at', '>', now())
                ->count()
        );

        // Baris lama sudah tidak bisa dipakai (used_at terisi)
        $this->assertNotNull($oldOtp->fresh()->used_at);
    }

    // ─── PIN gating ────────────────────────────────────────────────────────────

    public function test_must_change_pin_blocks_protected_routes(): void
    {
        $user = User::factory()->create(['must_change_pin' => true]);
        Sanctum::actingAs($user);

        $this->putJson('/api/me', ['name' => 'X'])
            ->assertForbidden()
            ->assertJsonPath('code', 'pin_change_required');
    }

    public function test_must_change_pin_allows_get_me(): void
    {
        $user = User::factory()->create(['must_change_pin' => true]);
        Sanctum::actingAs($user);

        $this->getJson('/api/me')->assertOk();
    }

    public function test_must_change_pin_allows_post_pin(): void
    {
        $user = User::factory()->create(['must_change_pin' => true, 'pin' => null]);
        Sanctum::actingAs($user);

        $this->postJson('/api/me/pin', [
            'pin'                  => '654321',
            'pin_confirmation'     => '654321',
        ])->assertOk();
    }
}
