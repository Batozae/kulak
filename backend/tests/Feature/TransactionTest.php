<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\Category;
use App\Models\Customer;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Sale;
use App\Models\Shift;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TransactionTest extends TestCase
{
    use RefreshDatabase;

    // Helper untuk setup kasir dan shift open
    private function setupCashierWithOpenShift(int $openingCash = 100000): array
    {
        $owner = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $shift = Shift::create([
            'business_id'  => $owner->business_id,
            'user_id'      => $cashier->id,
            'opened_at'    => now(),
            'opening_cash' => $openingCash,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        $category = Category::create([
            'business_id' => $owner->business_id,
            'name'        => 'Kategori Utama',
        ]);

        return [$owner, $cashier, $shift, $category];
    }

    // ─── 1. Checkout Sukses ──────────────────────────────────────────────────────

    public function test_checkout_completed_success_updates_stock_movements_and_cash(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Biskuit Enak',
            'sell_price'  => 10000,
            'avg_cost'    => 7000,
        ]);
        $product->forceFill(['stock_qty' => 50])->save();

        Sanctum::actingAs($cashier);

        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-checkout-success-01',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 3],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 50000,
            ],
        ])->assertCreated();

        $saleId = $res->json('data.id');
        $res->assertJsonPath('data.status', 'completed');
        $res->assertJsonPath('data.subtotal', 30000);
        $res->assertJsonPath('data.total', 30000);
        $res->assertJsonPath('data.paid_total', 50000);
        $res->assertJsonPath('data.change_amount', 20000);
        $this->assertNotNull($res->json('data.invoice_no'));

        // Cek stok berkurang
        $this->assertSame(47, $product->fresh()->stock_qty);

        // Cek stock_movements
        $movement = StockMovement::where('product_id', $product->id)->latest()->first();
        $this->assertNotNull($movement);
        $this->assertSame('sale', $movement->type);
        $this->assertSame(-3, $movement->qty_change);
        $this->assertSame(47, $movement->stock_after);
        $this->assertSame(7000, $movement->unit_cost);

        // Cek cash_movements type sale
        $this->assertDatabaseHas('cash_movements', [
            'shift_id' => $shift->id,
            'type'     => 'sale',
            'amount'   => 30000,
        ]);

        // Cek shift expected_cash realtime = 100000 + 30000 = 130000
        $ledger = app(\App\Services\CashLedgerService::class);
        $this->assertSame(130000, $ledger->expected($shift));

        // Cek cost_snapshot tersimpan di sale_items
        $this->assertDatabaseHas('sale_items', [
            'sale_id'       => $saleId,
            'product_id'    => $product->id,
            'cost_snapshot' => 7000,
        ]);
    }

    // ─── 2. Stok Kurang -> 409 & Rollback Total ──────────────────────────────────

    public function test_checkout_fails_with_409_when_stock_insufficient_and_rolls_back(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Langka',
            'sell_price'  => 10000,
            'avg_cost'    => 5000,
        ]);
        $product->forceFill(['stock_qty' => 2])->save();

        Sanctum::actingAs($cashier);

        // Beli 5 padahal stok 2 -> 409 insufficient_stock
        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-stok-kurang-01',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 5],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 50000,
            ],
        ])->assertStatus(409);

        $this->assertSame('insufficient_stock', $res->json('code'));
        $this->assertSame(2, $res->json('available'));

        // Pastikan tidak ada sale atau mutasi yang tersimpan (rollback total)
        $this->assertSame(2, $product->fresh()->stock_qty);
        $this->assertDatabaseMissing('sales', ['idempotency_key' => 'idem-stok-kurang-01']);
        $this->assertDatabaseMissing('stock_movements', ['product_id' => $product->id]);
        $this->assertDatabaseMissing('cash_movements', ['shift_id' => $shift->id]);
    }

    // ─── 3. Tanpa Shift Open -> 409 ──────────────────────────────────────────────

    public function test_checkout_without_open_shift_returns_409(): void
    {
        $owner = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);
        $category = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);
        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Item',
            'sell_price'  => 5000,
        ]);
        $product->forceFill(['stock_qty' => 10])->save();

        Sanctum::actingAs($cashier);

        // Belum open shift -> 409
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-no-shift-01',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 1],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 5000,
            ],
        ])->assertStatus(409);
    }

    // ─── 4. Replay Idempotency Key ──────────────────────────────────────────────

    public function test_replay_idempotency_key_does_not_deduct_stock_twice(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Idem',
            'sell_price'  => 10000,
        ]);
        $product->forceFill(['stock_qty' => 20])->save();

        Sanctum::actingAs($cashier);

        // Request 1 -> 201 Created
        $res1 = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-replay-001',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 2],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 20000,
            ],
        ])->assertCreated();

        $this->assertSame(18, $product->fresh()->stock_qty);

        // Request 2 dengan key sama -> 200 OK (idempotent), stok tetap 18
        $res2 = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-replay-001',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 2],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 20000,
            ],
        ])->assertOk();

        $this->assertSame($res1->json('data.id'), $res2->json('data.id'));
        $this->assertSame(18, $product->fresh()->stock_qty);
        $this->assertSame(1, StockMovement::where('product_id', $product->id)->count());
    }

    // ─── 5. Item Duplikat Digabung ───────────────────────────────────────────────

    public function test_duplicate_items_are_merged_in_checkout(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Gabung',
            'sell_price'  => 5000,
        ]);
        $product->forceFill(['stock_qty' => 20])->save();

        Sanctum::actingAs($cashier);

        // Kirim produk yang sama di baris berbeda (qty 2 dan 3) -> digabung jadi 5
        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-merge-001',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $product->id, 'qty' => 2],
                ['product_id' => $product->id, 'qty' => 3],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 25000,
            ],
        ])->assertCreated();

        $res->assertJsonCount(1, 'data.items');
        $res->assertJsonPath('data.items.0.qty', 5);
        $res->assertJsonPath('data.total', 25000);
        $this->assertSame(15, $product->fresh()->stock_qty);
    }

    // ─── 6. Promo Engine (Persen, Nominal, Best Deal, Bertumpuk, Min Purchase) ───

    public function test_pricing_promos_product_and_transaction(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Produk Promo',
            'sell_price'  => 10000,
        ]);
        $p1->forceFill(['stock_qty' => 50])->save();

        // Promo produk A: 10% (min_purchase 0) -> untuk subtotal 40000 = 4000
        $promoA = Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Diskon 10%',
            'type'         => 'percent',
            'scope'        => 'product',
            'product_id'   => $p1->id,
            'value'        => 10,
            'min_purchase' => 0,
            'is_active'    => true,
        ]);

        // Promo produk B: nominal 1500 per unit -> min(1500, 10000)*4 = 6000 (Lebih besar, harus terpilih!)
        $promoB = Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Potongan 1500',
            'type'         => 'nominal',
            'scope'        => 'product',
            'product_id'   => $p1->id,
            'value'        => 1500,
            'min_purchase' => 0,
            'is_active'    => true,
        ]);

        // Promo transaksi: 5% (min_purchase 30000)
        // Subtotal = 40000. Basis = 40000 - 6000 = 34000.
        // Diskon transaksi = floor(34000 * 5 / 100) = 1700.
        // Total diskon = 6000 + 1700 = 7700. Total = 32300.
        $promoTx = Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Diskon Tx 5%',
            'type'         => 'percent',
            'scope'        => 'transaction',
            'product_id'   => null,
            'value'        => 5,
            'min_purchase' => 30000,
            'is_active'    => true,
        ]);

        Sanctum::actingAs($cashier);

        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-promo-001',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $p1->id, 'qty' => 4],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 35000,
            ],
        ])->assertCreated();

        $res->assertJsonPath('data.subtotal', 40000);
        $res->assertJsonPath('data.items.0.discount', 6000);
        $res->assertJsonPath('data.items.0.promo_id', $promoB->id);
        $res->assertJsonPath('data.promo_id', $promoTx->id);
        $res->assertJsonPath('data.discount_total', 7700);
        $res->assertJsonPath('data.total', 32300);
        $res->assertJsonPath('data.change_amount', 2700);
    }

    public function test_expired_promo_is_ignored(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Produk Exp Promo',
            'sell_price'  => 10000,
        ]);
        $p1->forceFill(['stock_qty' => 10])->save();

        Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Diskon Kedaluwarsa',
            'type'         => 'percent',
            'scope'        => 'product',
            'product_id'   => $p1->id,
            'value'        => 50,
            'min_purchase' => 0,
            'starts_at'    => now()->subDays(10),
            'ends_at'      => now()->subDays(1),
            'is_active'    => true,
        ]);

        Sanctum::actingAs($cashier);

        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-exp-promo',
            'status'          => 'completed',
            'items'           => [
                ['product_id' => $p1->id, 'qty' => 1],
            ],
            'payment'         => [
                'method' => 'cash',
                'amount' => 10000,
            ],
        ])->assertCreated();

        $res->assertJsonPath('data.discount_total', 0);
        $res->assertJsonPath('data.total', 10000);
    }

    // ─── 7. Pembayaran: Cash Kembalian vs QRIS Harus Pas ────────────────────────

    public function test_payment_cash_and_qris_validation(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Produk Bayar',
            'sell_price'  => 15000,
        ]);
        $p1->forceFill(['stock_qty' => 20])->save();

        Sanctum::actingAs($cashier);

        // Cash kurang -> 422
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pay-cash-less',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 10000],
        ])->assertUnprocessable()->assertJsonValidationErrors('payment.amount');

        // QRIS tidak pas (lebih) -> 422
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pay-qris-more',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'qris', 'amount' => 20000],
        ])->assertUnprocessable()->assertJsonValidationErrors('payment.amount');

        // QRIS pas -> 201 OK
        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pay-qris-exact',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'qris', 'amount' => 15000, 'reference' => 'QRIS12345'],
        ])->assertCreated();

        $res->assertJsonPath('data.paid_total', 15000);
        $res->assertJsonPath('data.change_amount', 0);
    }

    // ─── 8. Pending, /pay (Recompute, Stock Check, Idempotent), Cancel ───────────

    public function test_pending_sale_lifecycle_pay_and_cancel(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Pending',
            'sell_price'  => 10000,
            'avg_cost'    => 6000,
        ]);
        $p1->forceFill(['stock_qty' => 5])->save();

        Sanctum::actingAs($cashier);

        // Buat sale status pending -> stok TIDAK berubah, invoice_no null
        $resPending = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pending-01',
            'status'          => 'pending',
            'items'           => [['product_id' => $p1->id, 'qty' => 3]],
        ])->assertCreated();

        $saleId = $resPending->json('data.id');
        $this->assertNull($resPending->json('data.invoice_no'));
        $this->assertSame(5, $p1->fresh()->stock_qty);

        // Bayar pending via POST /sales/{id}/pay
        $resPay = $this->postJson("/api/sales/{$saleId}/pay", [
            'payment' => [
                'method' => 'cash',
                'amount' => 30000,
            ],
        ])->assertOk();

        $resPay->assertJsonPath('data.status', 'completed');
        $this->assertNotNull($resPay->json('data.invoice_no'));
        $this->assertSame(2, $p1->fresh()->stock_qty);

        // /pay kedua kali -> 200 OK langsung (idempotent, tidak potong stok lagi)
        $this->postJson("/api/sales/{$saleId}/pay", [
            'payment' => ['method' => 'cash', 'amount' => 30000],
        ])->assertOk();
        $this->assertSame(2, $p1->fresh()->stock_qty);

        // Buat pending kedua lalu cancel
        $resPending2 = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pending-02',
            'status'          => 'pending',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
        ])->assertCreated();

        $saleId2 = $resPending2->json('data.id');
        $this->postJson("/api/sales/{$saleId2}/cancel")->assertOk()->assertJsonPath('data.status', 'cancelled');

        // Cancel lagi yang sudah cancelled -> 409
        $this->postJson("/api/sales/{$saleId2}/cancel")->assertStatus(409);
    }

    public function test_pay_pending_fails_if_stock_became_insufficient(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Habis',
            'sell_price'  => 10000,
        ]);
        $p1->forceFill(['stock_qty' => 3])->save();

        Sanctum::actingAs($cashier);

        // Pending 3 item
        $resPending = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-pending-habis',
            'status'          => 'pending',
            'items'           => [['product_id' => $p1->id, 'qty' => 3]],
        ])->assertCreated();
        $saleId = $resPending->json('data.id');

        // Simulasi stok berkurang karena transaksi lain menjadi 1
        $p1->forceFill(['stock_qty' => 1])->save();

        // Bayar pending -> 409 insufficient_stock
        $this->postJson("/api/sales/{$saleId}/pay", [
            'payment' => ['method' => 'cash', 'amount' => 30000],
        ])->assertStatus(409);

        $this->assertSame(1, $p1->fresh()->stock_qty);
    }

    // ─── 9. Urutan Invoice Harian (INV-YYYYMMDD-####) ─────────────────────────────

    public function test_daily_invoice_sequence(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Item Inv',
            'sell_price'  => 1000,
        ]);
        $p1->forceFill(['stock_qty' => 100])->save();

        Sanctum::actingAs($cashier);

        $dateWib = now()->setTimezone('Asia/Jakarta')->format('Ymd');

        $res1 = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-inv-1',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 1000],
        ])->assertCreated();

        $res2 = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-inv-2',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 1000],
        ])->assertCreated();

        $this->assertSame("INV-{$dateWib}-0001", $res1->json('data.invoice_no'));
        $this->assertSame("INV-{$dateWib}-0002", $res2->json('data.invoice_no'));
    }

    // ─── 10. Isolasi Bisnis & Keamanan ───────────────────────────────────────────

    public function test_business_isolation_and_security(): void
    {
        [$ownerA, $cashierA, $shiftA, $categoryA] = $this->setupCashierWithOpenShift();
        $ownerB = User::factory()->create();

        $categoryB = Category::create(['business_id' => $ownerB->business_id, 'name' => 'Cat B']);
        $productB = Product::create([
            'business_id' => $ownerB->business_id,
            'category_id' => $categoryB->id,
            'name'        => 'Produk Toko B',
            'sell_price'  => 5000,
        ]);
        $customerB = Customer::create([
            'business_id' => $ownerB->business_id,
            'name'        => 'Cust B',
            'phone'       => '081299998888',
        ]);

        Sanctum::actingAs($cashierA);

        // Produk milik bisnis lain -> 422
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-iso-prod',
            'status'          => 'completed',
            'items'           => [['product_id' => $productB->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 5000],
        ])->assertUnprocessable()->assertJsonValidationErrors('items.0.product_id');

        // Customer milik bisnis lain -> 422
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-iso-cust',
            'status'          => 'completed',
            'customer_id'     => $customerB->id,
            'items'           => [],
        ])->assertUnprocessable()->assertJsonValidationErrors('customer_id');

        // Owner POST /sales -> 403
        Sanctum::actingAs($ownerA);
        $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-owner-post',
            'status'          => 'completed',
            'items'           => [],
        ])->assertForbidden();
    }

    // ─── 11. Kasir Tidak Melihat Field Modal (cost_total, cost_snapshot) ─────────

    public function test_cashier_cannot_see_cost_total_and_cost_snapshot(): void
    {
        [$owner, $cashier, $shift, $category] = $this->setupCashierWithOpenShift();

        $p1 = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang Rahasia Modal',
            'sell_price'  => 10000,
            'avg_cost'    => 7500,
        ]);
        $p1->forceFill(['stock_qty' => 10])->save();

        Sanctum::actingAs($cashier);

        $res = $this->postJson('/api/sales', [
            'idempotency_key' => 'idem-hide-cost',
            'status'          => 'completed',
            'items'           => [['product_id' => $p1->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 10000],
        ])->assertCreated();

        // Kasir: cost_total dan items.*.cost_snapshot TIDAK ada
        $this->assertArrayNotHasKey('cost_total', $res->json('data'));
        $this->assertArrayNotHasKey('cost_snapshot', $res->json('data.items.0'));

        // Owner: cost_total dan items.*.cost_snapshot ADA
        Sanctum::actingAs($owner);
        $saleId = $res->json('data.id');
        $ownerRes = $this->getJson("/api/sales/{$saleId}")->assertOk();

        $this->assertArrayHasKey('cost_total', $ownerRes->json('data'));
        $this->assertSame(7500, $ownerRes->json('data.cost_total'));
        $this->assertArrayHasKey('cost_snapshot', $ownerRes->json('data.items.0'));
        $this->assertSame(7500, $ownerRes->json('data.items.0.cost_snapshot'));
    }
}
