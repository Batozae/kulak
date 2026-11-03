<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BusinessAccessTest extends TestCase
{
    use RefreshDatabase;

    public function test_guest_cannot_view_business(): void
    {
        $business = Business::factory()->create();

        $this->getJson("/api/businesses/{$business->id}")->assertUnauthorized();
    }

    public function test_owner_can_view_own_business(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->getJson("/api/businesses/{$owner->business_id}")->assertOk();
    }

    public function test_owner_cannot_view_other_business(): void
    {
        $owner = User::factory()->create();
        $other = Business::factory()->create();
        Sanctum::actingAs($owner);

        $this->getJson("/api/businesses/{$other->id}")->assertForbidden();
    }

    public function test_cashier_can_view_but_not_update_own_business(): void
    {
        $cashier = User::factory()->cashier()->create();
        Sanctum::actingAs($cashier);

        $this->getJson("/api/businesses/{$cashier->business_id}")->assertOk();

        $this->putJson("/api/businesses/{$cashier->business_id}", ['name' => 'Diganti'])
            ->assertForbidden();
    }

    public function test_owner_can_update_own_business(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->putJson("/api/businesses/{$owner->business_id}", ['name' => 'Nama Baru'])
            ->assertOk();

        $this->assertDatabaseHas('businesses', [
            'id' => $owner->business_id,
            'name' => 'Nama Baru',
        ]);
    }

    public function test_owner_cannot_update_other_business(): void
    {
        $owner = User::factory()->create();
        $other = Business::factory()->create(['name' => 'Asli']);
        Sanctum::actingAs($owner);

        $this->putJson("/api/businesses/{$other->id}", ['name' => 'Dibajak'])
            ->assertForbidden();

        $this->assertDatabaseHas('businesses', ['id' => $other->id, 'name' => 'Asli']);
    }

    public function test_update_validates_name(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        $this->putJson("/api/businesses/{$owner->business_id}", ['name' => ''])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');
    }
}
