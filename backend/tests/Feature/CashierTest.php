<?php

namespace Tests\Feature;

use App\Models\CashierPaySetting;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CashierTest extends TestCase
{
    use RefreshDatabase;

    // ─── List kasir ────────────────────────────────────────────────────────────

    public function test_owner_can_list_cashiers(): void
    {
        $owner = User::factory()->create();
        User::factory()->cashier()->count(2)->create(['business_id' => $owner->business_id]);
        Sanctum::actingAs($owner);

        $this->getJson('/api/cashiers')
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    public function test_owner_cannot_see_other_business_cashiers(): void
    {
        $owner = User::factory()->create();
        User::factory()->cashier()->count(3)->create(); // bisnis lain
        Sanctum::actingAs($owner);

        $this->getJson('/api/cashiers')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    // ─── Buat kasir ────────────────────────────────────────────────────────────

    public function test_owner_can_create_cashier_and_receives_temp_pin(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $res = $this->postJson('/api/cashiers', [
            'name'     => 'Kasir Baru',
            'username' => 'kasir.baru',
        ])->assertCreated();

        $res->assertJsonPath('data.must_change_pin', true);
        $this->assertNotNull($res->json('data.temp_pin'));
        $this->assertSame(6, strlen((string) $res->json('data.temp_pin')));
    }

    public function test_create_cashier_validates_username_format(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->postJson('/api/cashiers', [
            'name'     => 'Kasir X',
            'username' => 'HURUF_BESAR', // regex gagal
        ])->assertUnprocessable()->assertJsonValidationErrors('username');
    }

    public function test_create_cashier_username_must_be_globally_unique(): void
    {
        $owner  = User::factory()->create();
        User::factory()->cashier()->create(['username' => 'samausername']);
        Sanctum::actingAs($owner);

        $this->postJson('/api/cashiers', [
            'name'     => 'Kasir Lain',
            'username' => 'samausername',
        ])->assertUnprocessable()->assertJsonValidationErrors('username');
    }

    // ─── Update kasir ──────────────────────────────────────────────────────────

    public function test_owner_can_update_cashier(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create(['business_id' => $owner->business_id]);
        Sanctum::actingAs($owner);

        $this->putJson("/api/cashiers/{$cashier->id}", ['name' => 'Nama Diubah', 'is_active' => true])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nama Diubah');
    }

    public function test_deactivate_cashier_deletes_tokens(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id' => $owner->business_id,
            'is_active'   => true,
        ]);
        $cashier->createToken('test');
        $this->assertSame(1, $cashier->tokens()->count());

        Sanctum::actingAs($owner);

        $this->putJson("/api/cashiers/{$cashier->id}", ['is_active' => false])->assertOk();

        $this->assertSame(0, $cashier->tokens()->count());
    }

    public function test_update_cashier_from_other_business_returns_404(): void
    {
        $owner  = User::factory()->create();
        $other  = User::factory()->cashier()->create(); // bisnis lain
        Sanctum::actingAs($owner);

        $this->putJson("/api/cashiers/{$other->id}", ['name' => 'Bajak'])->assertNotFound();
    }

    // ─── Reset PIN ─────────────────────────────────────────────────────────────

    public function test_reset_pin_returns_temp_pin_and_clears_tokens(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id'    => $owner->business_id,
            'must_change_pin' => false,
        ]);
        $cashier->createToken('tok');
        Sanctum::actingAs($owner);

        $res = $this->postJson("/api/cashiers/{$cashier->id}/reset-pin")->assertOk();

        $this->assertNotNull($res->json('data.temp_pin'));
        $this->assertSame(0, $cashier->tokens()->count());
        $this->assertDatabaseHas('users', ['id' => $cashier->id, 'must_change_pin' => true]);
    }

    // ─── Pay setting ───────────────────────────────────────────────────────────

    public function test_get_pay_setting_returns_null_when_none(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create(['business_id' => $owner->business_id]);
        Sanctum::actingAs($owner);

        $this->getJson("/api/cashiers/{$cashier->id}/pay-setting")
            ->assertOk()
            ->assertJsonPath('data', null);
    }

    public function test_update_pay_setting_inserts_new_row_and_returns_latest(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create(['business_id' => $owner->business_id]);
        Sanctum::actingAs($owner);

        $this->putJson("/api/cashiers/{$cashier->id}/pay-setting", [
            'hourly_rate'    => 15000,
            'commission_pct' => 2.5,
        ])->assertOk()->assertJsonPath('data.hourly_rate', 15000);

        // Update lagi -> baris baru
        $this->putJson("/api/cashiers/{$cashier->id}/pay-setting", [
            'hourly_rate'    => 20000,
            'commission_pct' => 3.0,
        ])->assertOk()->assertJsonPath('data.hourly_rate', 20000);

        $this->assertSame(2, CashierPaySetting::where('user_id', $cashier->id)->count());
    }

    public function test_pay_setting_validates_commission_range(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create(['business_id' => $owner->business_id]);
        Sanctum::actingAs($owner);

        $this->putJson("/api/cashiers/{$cashier->id}/pay-setting", [
            'hourly_rate'    => 10000,
            'commission_pct' => 150, // invalid
        ])->assertUnprocessable()->assertJsonValidationErrors('commission_pct');
    }
}

