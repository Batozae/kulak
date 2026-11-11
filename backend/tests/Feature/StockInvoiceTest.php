<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Business;
use App\Models\Category;
use App\Models\Product;
use App\Models\StockMovement;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StockInvoiceTest extends TestCase
{
    use RefreshDatabase;

    private function biz(string $tag, string $role = 'owner'): array
    {
        $b = Business::forceCreate(['name' => "Toko $tag"]);
        $u = User::forceCreate([
            'business_id' => $b->id, 'role' => $role, 'name' => "U $tag",
            'email' => $role === 'owner' ? "$tag@kulak.test" : null,
            'username' => $role === 'cashier' ? "k$tag" : null,
            'password' => bcrypt('password'), 'is_active' => true, 'must_change_pin' => false,
        ]);
        $c = Category::forceCreate(['business_id' => $b->id, 'name' => 'Umum']);
        $s = Supplier::forceCreate(['business_id' => $b->id, 'name' => 'Sup', 'lead_time_days' => 3]);
        $p = Product::forceCreate([
            'business_id' => $b->id, 'category_id' => $c->id, 'supplier_id' => $s->id,
            'name' => 'Indomie', 'sell_price' => 3500, 'avg_cost' => 2800, 'stock_qty' => 40,
            'min_stock' => 0, 'target_cover_days' => 7, 'is_active' => true,
        ]);

        return compact('b', 'u', 's', 'p');
    }

    private function payload($s, $p, int $qty, int $cost): array
    {
        return [
            'supplier_id' => $s->id, 'invoice_date' => '2026-11-12', 'reference_no' => 'FK-1',
            'items' => [['product_id' => $p->id, 'qty' => $qty, 'unit_cost' => $cost]],
        ];
    }

    public function test_receive_updates_weighted_average_and_stock_once(): void
    {
        ['u' => $u, 's' => $s, 'p' => $p] = $this->biz('a');
        Sanctum::actingAs($u);

        $id = $this->postJson('/api/purchase-invoices', $this->payload($s, $p, 10, 3300))
            ->assertCreated()->assertJsonPath('data.total', 33000)->json('data.id');

        $this->postJson("/api/purchase-invoices/$id/receive")
            ->assertOk()->assertJsonPath('data.status', 'received');

        $p->refresh();
        $this->assertSame(50, $p->stock_qty);
        $this->assertSame(2900, $p->avg_cost);
        $this->assertNotNull($p->first_stocked_at);
        $this->assertDatabaseHas('stock_movements', [
            'product_id' => $p->id, 'type' => 'purchase', 'qty_change' => 10,
            'unit_cost' => 3300, 'stock_after' => 50,
        ]);
        $this->assertTrue(AuditLog::where('action', 'purchase_invoice.receive')->exists());

        $this->postJson("/api/purchase-invoices/$id/receive")->assertStatus(409);
        $this->assertSame(50, $p->fresh()->stock_qty);
    }

    public function test_receive_with_zero_stock_sets_avg_to_new_cost(): void
    {
        ['u' => $u, 's' => $s, 'p' => $p] = $this->biz('a');
        $p->stock_qty = 0;
        $p->save();
        Sanctum::actingAs($u);

        $id = $this->postJson('/api/purchase-invoices', $this->payload($s, $p, 5, 3000))->json('data.id');
        $this->postJson("/api/purchase-invoices/$id/receive")->assertOk();

        $this->assertSame(3000, $p->fresh()->avg_cost);
        $this->assertSame(5, $p->fresh()->stock_qty);
    }

    public function test_received_invoice_is_immutable_and_draft_can_be_deleted(): void
    {
        ['u' => $u, 's' => $s, 'p' => $p] = $this->biz('a');
        Sanctum::actingAs($u);

        $draft = $this->postJson('/api/purchase-invoices', $this->payload($s, $p, 1, 1000))->json('data.id');
        $this->deleteJson("/api/purchase-invoices/$draft")->assertOk();

        $id = $this->postJson('/api/purchase-invoices', $this->payload($s, $p, 1, 1000))->json('data.id');
        $this->postJson("/api/purchase-invoices/$id/receive")->assertOk();

        $this->putJson("/api/purchase-invoices/$id", $this->payload($s, $p, 2, 1000))->assertStatus(409);
        $this->deleteJson("/api/purchase-invoices/$id")->assertStatus(409);
    }

    public function test_invoice_rejects_duplicate_product_and_other_business_data(): void
    {
        ['u' => $u, 's' => $s, 'p' => $p] = $this->biz('a');
        ['s' => $s2, 'p' => $p2] = $this->biz('b');
        Sanctum::actingAs($u);

        $dup = $this->payload($s, $p, 1, 1000);
        $dup['items'][] = ['product_id' => $p->id, 'qty' => 1, 'unit_cost' => 1000];
        $this->postJson('/api/purchase-invoices', $dup)->assertStatus(422);

        $this->postJson('/api/purchase-invoices', $this->payload($s2, $p, 1, 1000))->assertStatus(422);
        $this->postJson('/api/purchase-invoices', $this->payload($s, $p2, 1, 1000))->assertStatus(422);
    }

    public function test_other_business_cannot_touch_invoice(): void
    {
        ['u' => $ua, 's' => $s, 'p' => $p] = $this->biz('a');
        ['u' => $ub] = $this->biz('b');

        Sanctum::actingAs($ua);
        $id = $this->postJson('/api/purchase-invoices', $this->payload($s, $p, 1, 1000))->json('data.id');

        Sanctum::actingAs($ub);
        $this->getJson("/api/purchase-invoices/$id")->assertNotFound();
        $this->postJson("/api/purchase-invoices/$id/receive")->assertNotFound();
        $this->deleteJson("/api/purchase-invoices/$id")->assertNotFound();
    }

    public function test_adjustment_requires_reason_and_cannot_make_stock_negative(): void
    {
        ['u' => $u, 'p' => $p] = $this->biz('a');
        Sanctum::actingAs($u);

        $this->postJson('/api/stock/adjustments', ['product_id' => $p->id, 'qty' => 3])->assertStatus(422);
        $this->postJson('/api/stock/adjustments', ['product_id' => $p->id, 'qty' => 41, 'reason' => 'Rusak'])->assertStatus(409);

        $this->postJson('/api/stock/adjustments', ['product_id' => $p->id, 'qty' => 3, 'reason' => 'Rusak'])->assertCreated();

        $this->assertSame(37, $p->fresh()->stock_qty);
        $this->assertDatabaseHas('stock_movements', [
            'product_id' => $p->id, 'type' => 'manual', 'qty_change' => -3, 'stock_after' => 37,
        ]);
        $this->assertTrue(AuditLog::where('action', 'stock.adjust')->exists());
    }

    public function test_opname_records_difference_with_reason_and_audit(): void
    {
        ['u' => $u, 'p' => $p] = $this->biz('a');
        Sanctum::actingAs($u);

        $this->postJson('/api/stock/opnames', ['items' => [['product_id' => $p->id, 'counted_qty' => 35]]])
            ->assertStatus(422);
        $this->assertSame(40, $p->fresh()->stock_qty);

        $this->postJson('/api/stock/opnames', ['items' => [
            ['product_id' => $p->id, 'counted_qty' => 35, 'reason' => 'Selisih hitung'],
        ]])->assertCreated()->assertJsonPath('data.items.0.diff', -5);

        $this->assertSame(35, $p->fresh()->stock_qty);
        $this->assertDatabaseHas('stock_movements', ['product_id' => $p->id, 'type' => 'opname', 'qty_change' => -5]);
        $this->assertTrue(AuditLog::where('action', 'stock.opname')->exists());
    }

    public function test_opname_without_difference_creates_no_movement(): void
    {
        ['u' => $u, 'p' => $p] = $this->biz('a');
        Sanctum::actingAs($u);

        $this->postJson('/api/stock/opnames', ['items' => [['product_id' => $p->id, 'counted_qty' => 40]]])
            ->assertCreated();

        $this->assertSame(0, StockMovement::where('product_id', $p->id)->count());
    }

    public function test_cashier_is_forbidden_on_stock_and_invoice_endpoints(): void
    {
        ['u' => $k] = $this->biz('a', 'cashier');
        Sanctum::actingAs($k);

        $this->getJson('/api/stock/movements')->assertForbidden();
        $this->postJson('/api/stock/adjustments', [])->assertForbidden();
        $this->getJson('/api/inventory/summary')->assertForbidden();
        $this->getJson('/api/purchase-invoices')->assertForbidden();
    }
}
