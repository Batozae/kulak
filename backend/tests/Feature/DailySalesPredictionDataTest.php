<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\User;
use App\Services\DailySalesAggregator;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class DailySalesPredictionDataTest extends TestCase
{
    use RefreshDatabase;

    private function productFor(string $tag, int $stock = 10): array
    {
        $business = Business::forceCreate(['name' => "Toko $tag"]);
        $user = User::forceCreate([
            'business_id' => $business->id, 'role' => 'owner', 'name' => "Pemilik $tag",
            'email' => "$tag@kulak.test", 'password' => bcrypt('password'), 'is_active' => true,
            'must_change_pin' => false,
        ]);
        $category = DB::table('categories')->insertGetId([
            'business_id' => $business->id, 'name' => 'Umum', 'created_at' => now(), 'updated_at' => now(),
        ]);
        $product = Product::forceCreate([
            'business_id' => $business->id, 'category_id' => $category, 'name' => "Produk $tag",
            'sell_price' => 1000, 'avg_cost' => 500, 'stock_qty' => $stock, 'min_stock' => 0,
            'target_cover_days' => 7, 'first_stocked_at' => Carbon::parse('2026-01-01 08:00:00', 'Asia/Jakarta'),
            'is_active' => true,
        ]);

        return compact('business', 'user', 'product');
    }

    private function sale(array $ctx, string $status, Carbon $completedAt, int $qty, int $discount = 0): Sale
    {
        $sale = Sale::forceCreate([
            'business_id' => $ctx['business']->id, 'cashier_id' => $ctx['user']->id,
            'status' => $status, 'subtotal' => $qty * 1000, 'discount_total' => $discount,
            'total' => $qty * 1000 - $discount, 'cost_total' => $qty * 500, 'paid_total' => $qty * 1000 - $discount,
            'change_amount' => 0, 'completed_at' => $completedAt, 'idempotency_key' => uniqid('key', true),
        ]);
        SaleItem::forceCreate([
            'business_id' => $ctx['business']->id, 'sale_id' => $sale->id, 'product_id' => $ctx['product']->id,
            'name_snapshot' => 'Produk', 'qty' => $qty, 'price' => 1000, 'cost_snapshot' => 500,
            'discount' => $discount,
        ]);

        return $sale;
    }

    public function test_aggregates_completed_sales_refunds_zero_days_and_stockout_idempotently(): void
    {
        $ctx = $this->productFor('agregat');
        $date = Carbon::parse('2026-11-12 12:00:00', 'Asia/Jakarta');
        $completed = $this->sale($ctx, 'completed', $date, 5, 500);
        $item = $completed->items()->first();
        $approvalId = DB::table('approval_requests')->insertGetId([
            'business_id' => $ctx['business']->id, 'type' => 'refund', 'requested_by' => $ctx['user']->id,
            'status' => 'approved', 'subject_type' => Sale::class, 'subject_id' => $completed->id,
            'payload' => json_encode([]), 'created_at' => now(), 'updated_at' => now(),
        ]);
        $returnId = DB::table('sale_returns')->insertGetId([
            'business_id' => $ctx['business']->id, 'sale_id' => $completed->id, 'approval_request_id' => $approvalId,
            'type' => 'refund', 'reason' => 'Salah barang', 'refund_amount' => 1000,
            'refund_method' => 'qris', 'created_at' => now(), 'updated_at' => now(),
        ]);
        DB::table('sale_return_items')->insert([
            'business_id' => $ctx['business']->id, 'return_id' => $returnId, 'sale_item_id' => $item->id,
            'qty' => 1, 'amount' => 900, 'created_at' => now(), 'updated_at' => now(),
        ]);
        $this->sale($ctx, 'voided', $date, 7);
        DB::table('stock_movements')->insert([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id, 'type' => 'sale',
            'qty_change' => -1, 'unit_cost' => 500, 'stock_after' => 0, 'user_id' => $ctx['user']->id,
            'created_at' => $date->copy()->setTime(14, 0), 'updated_at' => $date->copy()->setTime(14, 0),
        ]);

        $service = app(DailySalesAggregator::class);
        $this->assertSame(1, $service->aggregate($ctx['business']->id, $date));
        $row = DB::table('product_daily_sales')->where('product_id', $ctx['product']->id)->first();
        $this->assertSame(4, (int) $row->qty_sold);
        $this->assertSame(3600, (int) $row->revenue);
        $this->assertTrue((bool) $row->stockout_flag);
        $this->assertSame(1, $service->aggregate($ctx['business']->id, $date));
        $this->assertSame(1, DB::table('product_daily_sales')->where('product_id', $ctx['product']->id)->count());

        $zeroDate = $date->copy()->addDay();
        DB::table('stock_movements')->insert([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id, 'type' => 'purchase',
            'qty_change' => 10, 'unit_cost' => 500, 'stock_after' => 10, 'user_id' => $ctx['user']->id,
            'created_at' => $zeroDate->copy()->setTime(8, 0), 'updated_at' => $zeroDate->copy()->setTime(8, 0),
        ]);
        $this->assertSame(1, $service->aggregate($ctx['business']->id, $zeroDate));
        $zero = DB::table('product_daily_sales')->where('product_id', $ctx['product']->id)->whereDate('date', $zeroDate)->first();
        $this->assertSame(0, (int) $zero->qty_sold);
        $this->assertFalse((bool) $zero->stockout_flag);
    }

    public function test_aggregator_does_not_overwrite_simulated_rows_and_isolates_businesses(): void
    {
        $a = $this->productFor('isolasi-a');
        $b = $this->productFor('isolasi-b');
        $date = Carbon::parse('2026-11-12', 'Asia/Jakarta');
        DB::table('product_daily_sales')->insert([
            'business_id' => $a['business']->id, 'product_id' => $a['product']->id, 'date' => $date->toDateString(),
            'qty_sold' => 99, 'revenue' => 99000, 'stockout_flag' => false, 'is_simulated' => true,
            'created_at' => now(), 'updated_at' => now(),
        ]);
        $this->sale($b, 'completed', $date->copy()->setTime(10, 0), 3);

        app(DailySalesAggregator::class)->aggregate($a['business']->id, $date);
        app(DailySalesAggregator::class)->aggregate($b['business']->id, $date);

        $this->assertDatabaseHas('product_daily_sales', ['business_id' => $a['business']->id, 'qty_sold' => 99, 'is_simulated' => true]);
        $this->assertDatabaseHas('product_daily_sales', ['business_id' => $b['business']->id, 'qty_sold' => 3, 'is_simulated' => false]);
        $this->assertSame(1, DB::table('product_daily_sales')->where('business_id', $b['business']->id)->count());
    }

    public function test_simulator_is_deterministic_and_preserves_real_rows(): void
    {
        $ctx = $this->productFor('simulator');
        $date = Carbon::now('Asia/Jakarta')->subDays(2)->toDateString();
        DB::table('product_daily_sales')->insert([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id, 'date' => $date,
            'qty_sold' => 17, 'revenue' => 17000, 'stockout_flag' => false, 'is_simulated' => false,
            'created_at' => now(), 'updated_at' => now(),
        ]);

        $this->artisan('kulak:simulate-sales', ['business_id' => $ctx['business']->id, '--days' => 14, '--seed' => 42])->assertExitCode(0);
        $first = DB::table('product_daily_sales')->where('business_id', $ctx['business']->id)->where('is_simulated', true)->orderBy('date')
            ->get(['product_id', 'date', 'qty_sold', 'revenue', 'stockout_flag', 'is_simulated'])->toArray();
        $this->artisan('kulak:simulate-sales', ['business_id' => $ctx['business']->id, '--days' => 14, '--seed' => 42])->assertExitCode(0);
        $second = DB::table('product_daily_sales')->where('business_id', $ctx['business']->id)->where('is_simulated', true)->orderBy('date')
            ->get(['product_id', 'date', 'qty_sold', 'revenue', 'stockout_flag', 'is_simulated'])->toArray();

        $this->assertEquals($first, $second);
        $this->assertDatabaseHas('product_daily_sales', ['business_id' => $ctx['business']->id, 'date' => $date, 'qty_sold' => 17, 'is_simulated' => false]);
        $this->assertNotEmpty($first);
    }
}
