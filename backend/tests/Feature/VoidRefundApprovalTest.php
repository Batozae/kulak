<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Category;
use App\Models\CashMovement;
use App\Models\Product;
use App\Models\Sale;
use App\Models\Shift;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VoidRefundApprovalTest extends TestCase
{
    use RefreshDatabase;

    private function saleFixture(bool $cash = true): array
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id' => $owner->business_id,
            'must_change_pin' => false,
        ]);
        $shift = Shift::create([
            'business_id' => $owner->business_id, 'user_id' => $cashier->id,
            'opened_at' => now(), 'opening_cash' => 100000, 'status' => 'open', 'open_lock' => 1,
        ]);
        $category = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);
        $product = Product::create([
            'business_id' => $owner->business_id, 'category_id' => $category->id,
            'name' => 'Produk Return', 'sell_price' => 10000, 'avg_cost' => 6000,
        ]);
        $product->forceFill(['stock_qty' => 10])->save();

        Sanctum::actingAs($cashier);
        $response = $this->postJson('/api/sales', [
            'idempotency_key' => 'return-fixture-' . uniqid(),
            'status' => 'completed',
            'items' => [['product_id' => $product->id, 'qty' => 2]],
            'payment' => ['method' => $cash ? 'cash' : 'qris', 'amount' => 20000],
        ])->assertCreated();

        return [$owner, $cashier, $shift, $product, Sale::findOrFail($response->json('data.id'))];
    }

    public function test_cashier_can_request_void_without_stock_or_cash_change(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        $stockBefore = $product->fresh()->stock_qty;
        $cashBefore = CashMovement::count();

        Sanctum::actingAs($cashier);
        $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Salah input',
        ])->assertCreated()->assertJsonPath('data.status', 'pending');

        $this->assertSame($stockBefore, $product->fresh()->stock_qty);
        $this->assertSame($cashBefore, CashMovement::count());
    }

    public function test_duplicate_pending_request_and_excess_refund_are_rejected(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        Sanctum::actingAs($cashier);
        $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Salah input',
        ])->assertCreated();
        $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'refund', 'reason' => 'Salah jumlah',
            'items' => [['sale_item_id' => $sale->items()->first()->id, 'qty' => 1]],
        ])->assertStatus(409);

        $sale->approvalRequests()->delete();
        $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'refund', 'reason' => 'Terlalu banyak',
            'items' => [['sale_item_id' => $sale->items()->first()->id, 'qty' => 3]],
        ])->assertStatus(409);
    }

    public function test_owner_approve_void_restores_stock_cash_and_voids_sale(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        Sanctum::actingAs($cashier);
        $request = $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Pembatalan transaksi',
        ])->assertCreated();
        $approvalId = $request->json('data.id');

        Sanctum::actingAs($owner);
        $this->postJson("/api/approvals/{$approvalId}/approve")
            ->assertOk()->assertJsonPath('data.status', 'approved');

        $this->assertSame(10, $product->fresh()->stock_qty);
        $this->assertDatabaseHas('stock_movements', ['product_id' => $product->id, 'type' => 'return', 'qty_change' => 2]);
        $this->assertDatabaseHas('cash_movements', ['shift_id' => $shift->id, 'type' => 'refund', 'amount' => 20000]);
        $this->assertSame('voided', $sale->fresh()->status);
        $this->assertDatabaseHas('audit_logs', ['action' => 'approval.approve', 'subject_id' => $approvalId]);
    }

    public function test_cash_refund_approval_requires_requester_open_shift(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        Sanctum::actingAs($cashier);
        $request = $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Kasir tutup shift',
        ])->assertCreated();
        $shift->update(['status' => 'closed', 'open_lock' => null]);

        Sanctum::actingAs($owner);
        $this->postJson('/api/approvals/' . $request->json('data.id') . '/approve')->assertStatus(409);
        $this->assertSame(8, $product->fresh()->stock_qty);
        $this->assertDatabaseMissing('cash_movements', ['type' => 'refund']);
        $this->assertSame('completed', $sale->fresh()->status);
    }

    public function test_reject_requires_note_and_does_not_change_sale_stock_or_cash(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        Sanctum::actingAs($cashier);
        $request = $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Ditolak',
        ])->assertCreated();
        $approvalId = $request->json('data.id');
        Sanctum::actingAs($owner);
        $this->postJson("/api/approvals/{$approvalId}/reject", [])->assertUnprocessable()->assertJsonValidationErrors('note');
        $this->postJson("/api/approvals/{$approvalId}/reject", ['note' => 'Tidak memenuhi kebijakan'])
            ->assertOk()->assertJsonPath('data.status', 'rejected');

        $this->assertSame(8, $product->fresh()->stock_qty);
        $this->assertDatabaseMissing('cash_movements', ['type' => 'refund']);
        $this->assertSame('completed', $sale->fresh()->status);
    }

    public function test_approval_access_is_role_and_business_isolated(): void
    {
        [$owner, $cashier, $shift, $product, $sale] = $this->saleFixture();
        Sanctum::actingAs($cashier);
        $request = $this->postJson("/api/sales/{$sale->id}/return-requests", [
            'type' => 'void', 'reason' => 'Akses',
        ])->assertCreated();
        $approvalId = $request->json('data.id');
        $otherOwner = User::factory()->create(['must_change_pin' => false]);

        Sanctum::actingAs($cashier);
        $this->getJson('/api/approvals')->assertForbidden();
        Sanctum::actingAs($otherOwner);
        $this->postJson("/api/approvals/{$approvalId}/approve")->assertNotFound();
    }
}
