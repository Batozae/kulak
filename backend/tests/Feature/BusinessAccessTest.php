<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BusinessAccessTest extends TestCase
{
    use RefreshDatabase;

    // ─── GET /business ─────────────────────────────────────────────────────────

    public function test_guest_cannot_view_business(): void
    {
        $this->getJson('/api/business')->assertUnauthorized();
    }

    public function test_owner_can_view_own_business(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->getJson('/api/business')
            ->assertOk()
            ->assertJsonPath('data.id', $owner->business_id);
    }

    public function test_cashier_can_view_own_business(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        $this->getJson('/api/business')
            ->assertOk()
            ->assertJsonPath('data.id', $cashier->business_id);
    }

    // ─── PUT /business ─────────────────────────────────────────────────────────

    public function test_owner_can_update_own_business(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->putJson('/api/business', ['name' => 'Nama Baru'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nama Baru');

        $this->assertDatabaseHas('businesses', [
            'id'   => $owner->business_id,
            'name' => 'Nama Baru',
        ]);
    }

    public function test_cashier_cannot_update_business(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        $this->putJson('/api/business', ['name' => 'Diganti'])->assertForbidden();
    }

    public function test_update_validates_name(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->putJson('/api/business', ['name' => ''])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');
    }

    // ─── Tenant isolation ──────────────────────────────────────────────────────

    public function test_cashier_to_cashiers_route_returns_403(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        $this->getJson('/api/cashiers')->assertForbidden();
        $this->postJson('/api/cashiers', ['name' => 'X', 'username' => 'xyz'])->assertForbidden();
    }

    public function test_cashier_in_other_business_returns_404_on_pay_setting(): void
    {
        $owner  = User::factory()->create();
        $other  = User::factory()->cashier()->create(); // bisnis berbeda

        Sanctum::actingAs($owner);

        $this->getJson("/api/cashiers/{$other->id}/pay-setting")->assertNotFound();
    }

    // ─── Audit log tidak boleh mengandung PIN ──────────────────────────────────

    public function test_reset_pin_audit_log_does_not_contain_pin(): void
    {
        $owner  = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id'    => $owner->business_id,
            'must_change_pin' => false,
        ]);
        Sanctum::actingAs($owner);

        $this->postJson("/api/cashiers/{$cashier->id}/reset-pin")->assertOk();

        $log = \App\Models\AuditLog::latest()->first();
        $this->assertNotNull($log);
        $this->assertSame('cashier.reset_pin', $log->action);
        $this->assertArrayNotHasKey('pin', (array) $log->before);
        $this->assertArrayNotHasKey('pin', (array) $log->after);
        $this->assertArrayNotHasKey('temp_pin', (array) $log->after);
    }
}
