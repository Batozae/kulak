<?php

namespace Tests\Feature;

use App\Enums\ReturnType;
use App\Models\Category;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\SaleReturn;
use App\Models\SaleReturnItem;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportTest extends TestCase
{
    use RefreshDatabase;

    private function setupScenario(): array
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $catA = Category::create(['business_id' => $owner->business_id, 'name' => 'Makanan']);
        $catB = Category::create(['business_id' => $owner->business_id, 'name' => 'Minuman']);

        $productA = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $catA->id,
            'name'        => 'Biskuit',
            'barcode'     => 'BISK-01',
            'sell_price'  => 10000,
            'avg_cost'    => 6000,
        ]);
        $productB = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $catB->id,
            'name'        => 'Kopi Botol',
            'barcode'     => 'KOPI-02',
            'sell_price'  => 20000,
            'avg_cost'    => 12000,
        ]);

        // Sale 1: Normal completed
        $sale1 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'invoice_no'      => 'INV-001',
            'status'          => 'completed',
            'subtotal'        => 20000,
            'discount_total'  => 0,
            'total'           => 20000,
            'cost_total'      => 12000,
            'paid_total'      => 50000,
            'change_amount'   => 30000,
            'completed_at'    => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'idem-1',
        ]);
        SaleItem::create([
            'business_id'   => $owner->business_id,
            'sale_id'       => $sale1->id,
            'product_id'    => $productA->id,
            'name_snapshot' => $productA->name,
            'qty'           => 2,
            'price'         => 10000,
            'cost_snapshot' => 6000,
            'discount'      => 0,
        ]);
        SalePayment::create([
            'business_id' => $owner->business_id,
            'sale_id'     => $sale1->id,
            'method'      => 'cash',
            'amount'      => 50000,
        ]);

        // Sale 2: Completed with partial return (1 of 3 product B)
        $sale2 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'invoice_no'      => 'INV-002',
            'status'          => 'completed',
            'subtotal'        => 60000,
            'discount_total'  => 0,
            'total'           => 60000,
            'cost_total'      => 36000,
            'paid_total'      => 60000,
            'change_amount'   => 0,
            'completed_at'    => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'idem-2',
        ]);
        $item2 = SaleItem::create([
            'business_id'   => $owner->business_id,
            'sale_id'       => $sale2->id,
            'product_id'    => $productB->id,
            'name_snapshot' => $productB->name,
            'qty'           => 3,
            'price'         => 20000,
            'cost_snapshot' => 12000,
            'discount'      => 0,
        ]);
        SalePayment::create([
            'business_id' => $owner->business_id,
            'sale_id'     => $sale2->id,
            'method'      => 'qris',
            'amount'      => 60000,
        ]);
        $approvalId = \Illuminate\Support\Facades\DB::table('approval_requests')->insertGetId([
            'business_id'  => $owner->business_id,
            'type'         => 'refund',
            'requested_by' => $owner->id,
            'status'       => 'approved',
            'subject_type' => $sale2::class,
            'subject_id'   => $sale2->id,
            'payload'      => json_encode([]),
            'created_at'   => now(),
            'updated_at'   => now(),
        ]);
        $return2 = SaleReturn::forceCreate([
            'business_id'         => $owner->business_id,
            'sale_id'             => $sale2->id,
            'approval_request_id' => $approvalId,
            'type'                => ReturnType::Refund,
            'reason'              => 'Sebagian cacat',
            'refund_amount'       => 20000,
            'refund_method'       => 'qris',
        ]);
        SaleReturnItem::create([
            'business_id'  => $owner->business_id,
            'return_id'    => $return2->id,
            'sale_item_id' => $item2->id,
            'qty'          => 1,
            'amount'       => 20000,
        ]);

        // Sale 3: Fully voided (1 product A)
        $sale3 = Sale::create([
            'business_id'     => $owner->business_id,
            'cashier_id'      => $cashier->id,
            'invoice_no'      => 'INV-003',
            'status'          => 'voided',
            'subtotal'        => 10000,
            'discount_total'  => 0,
            'total'           => 10000,
            'cost_total'      => 6000,
            'paid_total'      => 10000,
            'change_amount'   => 0,
            'completed_at'    => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'idem-3',
        ]);
        $item3 = SaleItem::create([
            'business_id'   => $owner->business_id,
            'sale_id'       => $sale3->id,
            'product_id'    => $productA->id,
            'name_snapshot' => $productA->name,
            'qty'           => 1,
            'price'         => 10000,
            'cost_snapshot' => 6000,
            'discount'      => 0,
        ]);
        SalePayment::create([
            'business_id' => $owner->business_id,
            'sale_id'     => $sale3->id,
            'method'      => 'cash',
            'amount'      => 10000,
        ]);
        $approvalId3 = \Illuminate\Support\Facades\DB::table('approval_requests')->insertGetId([
            'business_id'  => $owner->business_id,
            'type'         => 'void',
            'requested_by' => $owner->id,
            'status'       => 'approved',
            'subject_type' => $sale3::class,
            'subject_id'   => $sale3->id,
            'payload'      => json_encode([]),
            'created_at'   => now(),
            'updated_at'   => now(),
        ]);
        $return3 = SaleReturn::forceCreate([
            'business_id'         => $owner->business_id,
            'sale_id'             => $sale3->id,
            'approval_request_id' => $approvalId3,
            'type'                => ReturnType::Void,
            'reason'              => 'Pembatalan transaksi',
            'refund_amount'       => 10000,
            'refund_method'       => 'cash',
        ]);
        SaleReturnItem::create([
            'business_id'  => $owner->business_id,
            'return_id'    => $return3->id,
            'sale_item_id' => $item3->id,
            'qty'          => 1,
            'amount'       => 10000,
        ]);

        return [$owner, $cashier, $productA, $productB, $catA, $catB];
    }

    public function test_cashier_is_forbidden_403_from_all_report_endpoints(): void
    {
        [$owner, $cashier] = $this->setupScenario();

        Sanctum::actingAs($cashier);

        $this->getJson('/api/reports/summary')->assertStatus(403);
        $this->getJson('/api/reports/comparison')->assertStatus(403);
        $this->getJson('/api/reports/trend')->assertStatus(403);
        $this->getJson('/api/reports/by-category')->assertStatus(403);
        $this->getJson('/api/reports/products-sold')->assertStatus(403);
    }

    public function test_date_parameter_validation(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        Sanctum::actingAs($owner);

        // Invalid date format
        $this->getJson('/api/reports/summary?from=invalid-date')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['from']);

        // Inverted dates: to < from
        $this->getJson('/api/reports/summary?from=2026-11-15&to=2026-11-10')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['to']);

        // Range > 366 days
        $this->getJson('/api/reports/summary?from=2025-01-01&to=2026-02-01')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['to']);

        // Invalid trend granularity
        $this->getJson('/api/reports/trend?granularity=yearly')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['granularity']);

        // Invalid products-sold sort
        $this->getJson('/api/reports/products-sold?sort=invalid')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['sort']);

        // Limit > 100
        $this->getJson('/api/reports/products-sold?limit=150')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['limit']);
    }

    public function test_cross_business_isolation(): void
    {
        $ownerA = User::factory()->create(['must_change_pin' => false]);
        $ownerB = User::factory()->create(['must_change_pin' => false]);

        // Sale in Business A
        Sale::create([
            'business_id'     => $ownerA->business_id,
            'cashier_id'      => $ownerA->id,
            'invoice_no'      => 'INV-A-1',
            'status'          => 'completed',
            'subtotal'        => 100000,
            'discount_total'  => 0,
            'total'           => 100000,
            'cost_total'      => 60000,
            'paid_total'      => 100000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'biz-a-1',
        ]);

        // Sale in Business B
        Sale::create([
            'business_id'     => $ownerB->business_id,
            'cashier_id'      => $ownerB->id,
            'invoice_no'      => 'INV-B-1',
            'status'          => 'completed',
            'subtotal'        => 50000,
            'discount_total'  => 0,
            'total'           => 50000,
            'cost_total'      => 30000,
            'paid_total'      => 50000,
            'change_amount'   => 0,
            'completed_at'    => now(),
            'idempotency_key' => 'biz-b-1',
        ]);

        Sanctum::actingAs($ownerA);
        $resA = $this->getJson('/api/reports/summary')->assertOk();
        $this->assertSame(100000, $resA->json('data.net_sales'));

        Sanctum::actingAs($ownerB);
        $resB = $this->getJson('/api/reports/summary')->assertOk();
        $this->assertSame(50000, $resB->json('data.net_sales'));
    }

    public function test_manual_calculation_scenario_summary_and_comparison(): void
    {
        [$owner, $cashier, $productA, $productB, $catA, $catB] = $this->setupScenario();

        Sanctum::actingAs($owner);

        // 1. GET /api/reports/summary
        $summary = $this->getJson('/api/reports/summary')->assertOk()->json('data');

        $this->assertSame(90000, $summary['gross_sales']);
        $this->assertSame(30000, $summary['refunds_total']);
        $this->assertSame(60000, $summary['net_sales']);
        $this->assertSame(36000, $summary['cogs']);
        $this->assertSame(24000, $summary['gross_profit']);
        $this->assertEquals(40.0, $summary['margin_pct']);
        $this->assertSame(2, $summary['transactions']);
        $this->assertSame(1, $summary['voided_count']);
        $this->assertSame(30000, $summary['avg_basket']);
        $this->assertSame(4, $summary['items_sold']);
        $this->assertSame(0, $summary['discount_total']);
        $this->assertSame(30000, $summary['by_method']['cash']);
        $this->assertSame(60000, $summary['by_method']['qris']);

        // 2. GET /api/reports/comparison
        $comparison = $this->getJson('/api/reports/comparison')->assertOk()->json('data');

        $this->assertSame(60000, $comparison['current']['net_sales']);
        $this->assertSame(24000, $comparison['current']['gross_profit']);
        $this->assertSame(2, $comparison['current']['transactions']);
        $this->assertSame(4, $comparison['current']['items_sold']);

        $this->assertSame(0, $comparison['previous']['net_sales']);
        $this->assertSame(0, $comparison['previous']['gross_profit']);
        $this->assertSame(0, $comparison['previous']['transactions']);
        $this->assertSame(0, $comparison['previous']['items_sold']);

        $deltaByField = collect($comparison['delta'])->keyBy('field');
        $this->assertSame(60000, $deltaByField['net_sales']['abs']);
        $this->assertNull($deltaByField['net_sales']['pct']);
        $this->assertSame(24000, $deltaByField['gross_profit']['abs']);
        $this->assertNull($deltaByField['gross_profit']['pct']);
        $this->assertSame(2, $deltaByField['transactions']['abs']);
        $this->assertNull($deltaByField['transactions']['pct']);
        $this->assertSame(4, $deltaByField['items_sold']['abs']);
        $this->assertNull($deltaByField['items_sold']['pct']);

        // 3. GET /api/reports/by-category
        $byCategory = $this->getJson('/api/reports/by-category')->assertOk();
        $this->assertArrayHasKey('note', $byCategory->json('meta'));
        $catData = collect($byCategory->json('data'))->keyBy('category_name');

        $this->assertSame(20000, $catData['Makanan']['net_sales']);
        $this->assertSame(2, $catData['Makanan']['qty']);
        $this->assertSame(8000, $catData['Makanan']['gross_profit']);

        $this->assertSame(40000, $catData['Minuman']['net_sales']);
        $this->assertSame(2, $catData['Minuman']['qty']);
        $this->assertSame(16000, $catData['Minuman']['gross_profit']);

        // 4. GET /api/reports/products-sold?sort=revenue
        $productsSold = $this->getJson('/api/reports/products-sold?sort=revenue')->assertOk()->json('data');
        $this->assertCount(2, $productsSold);
        $this->assertSame('Kopi Botol', $productsSold[0]['name']);
        $this->assertSame(40000, $productsSold[0]['revenue']);
        $this->assertSame(2, $productsSold[0]['qty']);
        $this->assertSame(16000, $productsSold[0]['gross_profit']);

        $this->assertSame('Biskuit', $productsSold[1]['name']);
        $this->assertSame(20000, $productsSold[1]['revenue']);
        $this->assertSame(2, $productsSold[1]['qty']);
        $this->assertSame(8000, $productsSold[1]['gross_profit']);

        // 5. GET /api/reports/trend?granularity=day
        $trend = $this->getJson('/api/reports/trend?granularity=day')->assertOk()->json('data');
        $this->assertNotEmpty($trend);
        $todayStr = Carbon::now('Asia/Jakarta')->toDateString();
        $todayBucket = collect($trend)->firstWhere('bucket', $todayStr);
        $this->assertNotNull($todayBucket);
        $this->assertSame(60000, $todayBucket['net_sales']);
        $this->assertSame(24000, $todayBucket['gross_profit']);
        $this->assertSame(2, $todayBucket['transactions']);
        $this->assertSame(4, $todayBucket['items_sold']);
    }
}
