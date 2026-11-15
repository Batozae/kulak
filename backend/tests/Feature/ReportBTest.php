<?php

namespace Tests\Feature;

use App\Enums\ApprovalStatus;
use App\Enums\ReturnType;
use App\Models\ApprovalRequest;
use App\Models\AuditLog;
use App\Models\CashMovement;
use App\Models\Category;
use App\Models\Customer;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\SaleReturn;
use App\Models\Shift;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportBTest extends TestCase
{
    use RefreshDatabase;

    public function test_kasir_forbidden_403_from_all_report_b_endpoints(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        Sanctum::actingAs($cashier);

        $this->getJson('/api/reports/discounts')->assertStatus(403);
        $this->getJson('/api/reports/voids')->assertStatus(403);
        $this->getJson('/api/reports/cash')->assertStatus(403);
        $this->getJson('/api/reports/customers')->assertStatus(403);
        $this->getJson('/api/audit-logs')->assertStatus(403);
    }

    public function test_rentang_tanggal_lebih_dari_366_hari_returns_422(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        Sanctum::actingAs($owner);

        $params = 'from=2024-01-01&to=2025-02-01'; // 398 days

        $this->getJson("/api/reports/discounts?{$params}")->assertStatus(422)->assertJsonValidationErrors(['to']);
        $this->getJson("/api/reports/voids?{$params}")->assertStatus(422)->assertJsonValidationErrors(['to']);
        $this->getJson("/api/reports/cash?{$params}")->assertStatus(422)->assertJsonValidationErrors(['to']);
        $this->getJson("/api/reports/customers?{$params}")->assertStatus(422)->assertJsonValidationErrors(['to']);
        $this->getJson("/api/audit-logs?{$params}")->assertStatus(422)->assertJsonValidationErrors(['to']);
    }

    public function test_discounts_does_not_double_count_and_separates_per_promo(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $category = Category::create(['business_id' => $owner->business_id, 'name' => 'Kategori 1']);
        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Barang A',
            'sell_price'  => 20000,
            'avg_cost'    => 10000,
        ]);

        $promoProduct = Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Diskon Produk A',
            'type'         => 'nominal',
            'scope'        => 'product',
            'product_id'   => $product->id,
            'value'        => 2000,
            'min_purchase' => 0,
            'is_active'    => true,
        ]);

        $promoTx = Promo::create([
            'business_id'  => $owner->business_id,
            'name'         => 'Diskon Transaksi 10rb',
            'type'         => 'nominal',
            'scope'        => 'transaction',
            'product_id'   => null,
            'value'        => 10000,
            'min_purchase' => 0,
            'is_active'    => true,
        ]);

        // Sale 1: only product promo (2 qty * 2000 = 4000)
        $sale1 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'promo_id'        => null,
            'status'          => 'completed',
            'subtotal'        => 40000,
            'discount_total'  => 4000,
            'total'           => 36000,
            'cost_total'      => 20000,
            'paid_total'      => 36000,
            'change_amount'   => 0,
            'completed_at'    => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'disc-1',
        ]);
        SaleItem::create([
            'business_id'   => $owner->business_id,
            'sale_id'       => $sale1->id,
            'product_id'    => $product->id,
            'name_snapshot' => $product->name,
            'qty'           => 2,
            'price'         => 20000,
            'cost_snapshot' => 10000,
            'discount'      => 4000,
            'promo_id'      => $promoProduct->id,
        ]);

        // Sale 2: product promo (3 qty * 2000 = 6000) + tx promo (10000) -> total discount = 16000
        $sale2 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'promo_id'        => $promoTx->id,
            'status'          => 'completed',
            'subtotal'        => 60000,
            'discount_total'  => 16000,
            'total'           => 44000,
            'cost_total'      => 30000,
            'paid_total'      => 44000,
            'change_amount'   => 0,
            'completed_at'    => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'disc-2',
        ]);
        SaleItem::create([
            'business_id'   => $owner->business_id,
            'sale_id'       => $sale2->id,
            'product_id'    => $product->id,
            'name_snapshot' => $product->name,
            'qty'           => 3,
            'price'         => 20000,
            'cost_snapshot' => 10000,
            'discount'      => 6000,
            'promo_id'      => $promoProduct->id,
        ]);

        Sanctum::actingAs($owner);
        $res = $this->getJson('/api/reports/discounts')->assertOk();

        // Total diskon 4000 + 16000 = 20000
        $res->assertJsonPath('data.total_discount', 20000);
        $res->assertJsonPath('data.discounted_transactions', 2);

        $promos = collect($res->json('data.promos'))->keyBy('promo_id');

        // Promo produk: digunakan di 2 transaksi, total 4000 + 6000 = 10000
        $this->assertTrue($promos->has($promoProduct->id));
        $this->assertSame(2, $promos[$promoProduct->id]['transactions']);
        $this->assertSame(10000, $promos[$promoProduct->id]['discount_amount']);

        // Promo transaksi: digunakan di 1 transaksi, total 10000
        $this->assertTrue($promos->has($promoTx->id));
        $this->assertSame(1, $promos[$promoTx->id]['transactions']);
        $this->assertSame(10000, $promos[$promoTx->id]['discount_amount']);

        // Baris tanpa promo hadir
        $none = collect($res->json('data.promos'))->firstWhere('promo_id', null);
        $this->assertNotNull($none);
        $this->assertSame('Tanpa Promo', $none['name']);
        $this->assertSame(0, $none['discount_amount']);
    }

    public function test_voids_loads_void_and_refund_and_summary_by_type_cashier_and_rejected(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier1 = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
            'name'            => 'Kasir Satu',
        ]);
        $cashier2 = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
            'name'            => 'Kasir Dua',
        ]);

        $sale1 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier1->id,
            'invoice_no'      => 'INV-01',
            'status'          => 'completed',
            'subtotal'        => 30000,
            'discount_total'  => 0,
            'total'           => 30000,
            'paid_total'      => 30000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'void-sale-1',
        ]);
        $approvalRefund = ApprovalRequest::create([
            'business_id'  => $owner->business_id,
            'type'         => ReturnType::Refund,
            'requested_by' => $cashier1->id,
            'status'       => ApprovalStatus::Approved,
            'subject_type' => Sale::class,
            'subject_id'   => $sale1->id,
            'payload'      => ['reason' => 'Rusak', 'refund_amount' => 15000],
            'decided_by'   => $owner->id,
            'decided_at'   => now(),
        ]);
        SaleReturn::create([
            'business_id'         => $owner->business_id,
            'sale_id'             => $sale1->id,
            'approval_request_id' => $approvalRefund->id,
            'type'                => ReturnType::Refund,
            'reason'              => 'Rusak',
            'refund_amount'       => 15000,
            'refund_method'       => 'cash',
        ]);

        $sale2 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier2->id,
            'invoice_no'      => 'INV-02',
            'status'          => 'voided',
            'subtotal'        => 50000,
            'discount_total'  => 0,
            'total'           => 50000,
            'paid_total'      => 50000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'void-sale-2',
        ]);
        $approvalVoid = ApprovalRequest::create([
            'business_id'  => $owner->business_id,
            'type'         => ReturnType::Void,
            'requested_by' => $cashier2->id,
            'status'       => ApprovalStatus::Approved,
            'subject_type' => Sale::class,
            'subject_id'   => $sale2->id,
            'payload'      => ['reason' => 'Batal', 'refund_amount' => 50000],
            'decided_by'   => $owner->id,
            'decided_at'   => now(),
        ]);
        SaleReturn::create([
            'business_id'         => $owner->business_id,
            'sale_id'             => $sale2->id,
            'approval_request_id' => $approvalVoid->id,
            'type'                => ReturnType::Void,
            'reason'              => 'Batal',
            'refund_amount'       => 50000,
            'refund_method'       => 'cash',
        ]);

        // 1 rejected approval request
        ApprovalRequest::create([
            'business_id'  => $owner->business_id,
            'type'         => ReturnType::Refund,
            'requested_by' => $cashier1->id,
            'status'       => ApprovalStatus::Rejected,
            'subject_type' => Sale::class,
            'subject_id'   => $sale1->id,
            'payload'      => ['reason' => 'Salah barang', 'refund_amount' => 10000],
            'decided_by'   => $owner->id,
            'decided_at'   => now(),
            'note'         => 'Tidak sesuai ketentuan',
        ]);

        Sanctum::actingAs($owner);
        $res = $this->getJson('/api/reports/voids')->assertOk();

        $this->assertCount(2, $res->json('data'));

        // Meta summary assertions
        $res->assertJsonPath('meta.summary.total_count', 2);
        $res->assertJsonPath('meta.summary.total_amount', 65000);
        $res->assertJsonPath('meta.summary.by_type.void.count', 1);
        $res->assertJsonPath('meta.summary.by_type.void.total', 50000);
        $res->assertJsonPath('meta.summary.by_type.refund.count', 1);
        $res->assertJsonPath('meta.summary.by_type.refund.total', 15000);
        $res->assertJsonPath('meta.summary.rejected_count', 1);

        $cashierSummary = collect($res->json('meta.summary.by_cashier'))->keyBy('cashier_id');
        $this->assertSame(15000, $cashierSummary[$cashier1->id]['total']);
        $this->assertSame(50000, $cashierSummary[$cashier2->id]['total']);
    }

    public function test_cash_reports_shift_difference_and_open_shift_has_no_counted_cash(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        // Shift 1: closed with difference
        $shift1 = Shift::create([
            'business_id'   => $owner->business_id,
            'user_id'       => $cashier->id,
            'status'        => 'closed',
            'opening_cash'  => 100000,
            'expected_cash' => 120000,
            'counted_cash'  => 110000,
            'difference'    => -10000,
            'opened_at'     => now()->subHours(8),
            'closed_at'     => now()->subHours(2),
            'closed_by'     => $cashier->id,
            'close_note'    => 'Selisih 10rb',
        ]);
        CashMovement::create([
            'business_id' => $owner->business_id,
            'shift_id'    => $shift1->id,
            'type'        => 'in',
            'amount'      => 20000,
        ]);

        // Shift 2: open
        $shift2 = Shift::create([
            'business_id'   => $owner->business_id,
            'user_id'       => $cashier->id,
            'status'        => 'open',
            'opening_cash'  => 200000,
            'expected_cash' => null,
            'counted_cash'  => null,
            'difference'    => null,
            'opened_at'     => now()->subHour(),
            'open_lock'     => 1,
        ]);
        CashMovement::create([
            'business_id' => $owner->business_id,
            'shift_id'    => $shift2->id,
            'type'        => 'in',
            'amount'      => 50000,
        ]);

        Sanctum::actingAs($owner);
        $res = $this->getJson('/api/reports/cash')->assertOk();

        $shifts = collect($res->json('data'))->keyBy('id');

        // Open shift: counted_cash & difference null, expected_cash = 250000 running
        $this->assertNull($shifts[$shift2->id]['counted_cash']);
        $this->assertNull($shifts[$shift2->id]['difference']);
        $this->assertSame(250000, $shifts[$shift2->id]['expected_cash']);

        // Closed shift: difference = -10000, counted_cash = 110000
        $this->assertSame(110000, $shifts[$shift1->id]['counted_cash']);
        $this->assertSame(-10000, $shifts[$shift1->id]['difference']);

        // Meta summary
        $res->assertJsonPath('meta.summary.total_shifts', 2);
        $res->assertJsonPath('meta.summary.difference_shifts_count', 1);
        $res->assertJsonPath('meta.summary.total_difference', -10000);
    }

    public function test_customers_net_spend_deducts_returns_and_new_customers_counted(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $customer1 = Customer::create([
            'business_id' => $owner->business_id,
            'name'        => 'Pelanggan Satu',
            'phone'       => '081234567891',
        ]);
        $customer2 = Customer::create([
            'business_id' => $owner->business_id,
            'name'        => 'Pelanggan Dua',
            'phone'       => '081234567892',
        ]);

        // Customer 1: sale 100,000, return 25,000 -> net spend 75,000
        $sale1 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'customer_id'     => $customer1->id,
            'status'          => 'completed',
            'subtotal'        => 100000,
            'discount_total'  => 0,
            'total'           => 100000,
            'paid_total'      => 100000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'cust-sale-1',
        ]);
        $approvalRefund = ApprovalRequest::create([
            'business_id'  => $owner->business_id,
            'type'         => ReturnType::Refund,
            'requested_by' => $cashier->id,
            'status'       => ApprovalStatus::Approved,
            'subject_type' => Sale::class,
            'subject_id'   => $sale1->id,
            'payload'      => ['reason' => 'Retur pelanggan', 'refund_amount' => 25000],
            'decided_by'   => $owner->id,
            'decided_at'   => now(),
        ]);
        SaleReturn::create([
            'business_id'         => $owner->business_id,
            'sale_id'             => $sale1->id,
            'approval_request_id' => $approvalRefund->id,
            'type'                => ReturnType::Refund,
            'reason'              => 'Retur pelanggan',
            'refund_amount'       => 25000,
            'refund_method'       => 'cash',
        ]);

        // Customer 2: sale 50,000, no return -> net spend 50,000
        Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'customer_id'     => $customer2->id,
            'status'          => 'completed',
            'subtotal'        => 50000,
            'discount_total'  => 0,
            'total'           => 50000,
            'paid_total'      => 50000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'cust-sale-2',
        ]);

        // Sale without customer: 30,000
        Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'customer_id'     => null,
            'status'          => 'completed',
            'subtotal'        => 30000,
            'discount_total'  => 0,
            'total'           => 30000,
            'paid_total'      => 30000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'cust-sale-3',
        ]);

        Sanctum::actingAs($owner);
        $res = $this->getJson('/api/reports/customers?sort=spend')->assertOk();

        $data = $res->json('data');
        $this->assertCount(2, $data);
        $this->assertSame($customer1->id, $data[0]['customer_id']);
        $this->assertSame(75000, $data[0]['net_spend']);
        $this->assertSame(1, $data[0]['transactions']);

        $this->assertSame($customer2->id, $data[1]['customer_id']);
        $this->assertSame(50000, $data[1]['net_spend']);

        // Summary
        $res->assertJsonPath('meta.summary.new_customers', 2);
        $res->assertJsonPath('meta.summary.total_transactions', 3);
        $res->assertJsonPath('meta.summary.customer_transactions', 2);
        $this->assertEquals(66.67, $res->json('meta.summary.customer_transactions_pct'));
    }

    public function test_audit_logs_filters_action_user_date_and_sanitizes_and_business_isolation(): void
    {
        $ownerA = User::factory()->create(['must_change_pin' => false]);
        $userA1 = User::factory()->cashier()->create([
            'business_id'     => $ownerA->business_id,
            'must_change_pin' => false,
        ]);

        $ownerB = User::factory()->create(['must_change_pin' => false]);
        $userB1 = User::factory()->cashier()->create([
            'business_id'     => $ownerB->business_id,
            'must_change_pin' => false,
        ]);

        // Log 1: Business A, User A1, sensitive fields
        AuditLog::create([
            'business_id'  => $ownerA->business_id,
            'user_id'      => $userA1->id,
            'action'       => 'product.price_change',
            'subject_type' => Product::class,
            'subject_id'   => 1,
            'before'       => ['price' => 10000, 'password' => 'secret_123'],
            'after'        => ['price' => 12000, 'pin' => '999999'],
        ]);

        // Log 2: Business A, Owner A, different action
        AuditLog::create([
            'business_id'  => $ownerA->business_id,
            'user_id'      => $ownerA->id,
            'action'       => 'stock.opname',
            'subject_type' => null,
            'subject_id'   => null,
            'before'       => ['qty' => 5],
            'after'        => ['qty' => 4],
        ]);

        // Log 3: Business B
        AuditLog::create([
            'business_id'  => $ownerB->business_id,
            'user_id'      => $userB1->id,
            'action'       => 'product.price_change',
            'subject_type' => Product::class,
            'subject_id'   => 1,
            'before'       => ['price' => 50000],
            'after'        => ['price' => 60000],
        ]);

        Sanctum::actingAs($ownerA);

        // All logs for Business A (2 logs, Business B's log is absent)
        $resAll = $this->getJson('/api/audit-logs')->assertOk();
        $this->assertCount(2, $resAll->json('data'));

        // Sensitive fields sanitized
        $first = collect($resAll->json('data'))->firstWhere('action', 'product.price_change');
        $this->assertArrayNotHasKey('password', $first['before'] ?? []);
        $this->assertArrayNotHasKey('pin', $first['after'] ?? []);
        $this->assertSame(10000, $first['before']['price']);
        $this->assertSame(12000, $first['after']['price']);

        // Filter by action
        $resAction = $this->getJson('/api/audit-logs?action=stock.opname')->assertOk();
        $this->assertCount(1, $resAction->json('data'));
        $this->assertSame('stock.opname', $resAction->json('data.0.action'));

        // Filter by user_id of other business -> 404
        $this->getJson("/api/audit-logs?user_id={$userB1->id}")->assertStatus(404);

        // Filter by user_id of own business -> 200
        $resUser = $this->getJson("/api/audit-logs?user_id={$userA1->id}")->assertOk();
        $this->assertCount(1, $resUser->json('data'));
        $this->assertSame($userA1->id, $resUser->json('data.0.user.id'));
    }
}
