<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\Category;
use App\Models\ForecastBacktest;
use App\Models\Notification;
use App\Models\Product;
use App\Models\ProductDailySale;
use App\Models\PurchaseInvoice;
use App\Models\PurchaseInvoiceItem;
use App\Models\RestockPrediction;
use App\Models\Supplier;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PredictionStageCTest extends TestCase
{
    use RefreshDatabase;

    private function businessFor(string $tag, string $role = 'owner'): array
    {
        $business = Business::forceCreate(['name' => "Toko $tag"]);
        $user = User::forceCreate([
            'business_id' => $business->id, 'role' => $role, 'name' => "User $tag",
            'email' => $role === 'owner' ? "$tag@kulak.test" : null,
            'username' => $role === 'cashier' ? "kasir_$tag" : null,
            'password' => bcrypt('password'), 'is_active' => true, 'must_change_pin' => false,
        ]);
        $category = Category::forceCreate(['business_id' => $business->id, 'name' => 'Umum']);
        return compact('business', 'user', 'category');
    }

    private function supplier(array $ctx, string $name): Supplier
    {
        return Supplier::forceCreate([
            'business_id' => $ctx['business']->id, 'name' => $name, 'lead_time_days' => 3,
        ]);
    }

    private function product(array $ctx, string $name, ?Supplier $supplier = null, int $stock = 0, int $cost = 500): Product
    {
        return Product::forceCreate([
            'business_id' => $ctx['business']->id, 'category_id' => $ctx['category']->id,
            'supplier_id' => $supplier?->id, 'name' => $name, 'sell_price' => 1000,
            'avg_cost' => $cost, 'stock_qty' => $stock, 'min_stock' => 0,
            'target_cover_days' => 7, 'is_active' => true,
        ]);
    }

    private function prediction(Product $product, Carbon $date, int $suggested = 10, int $rop = 5, string $model = 'moving_average'): RestockPrediction
    {
        return RestockPrediction::forceCreate([
            'business_id' => $product->business_id, 'product_id' => $product->id,
            'computed_on' => $date->toDateString(), 'model' => $model, 'daily_rate' => 10,
            'days_left' => 0, 'safety_stock' => 0, 'reorder_point' => $rop,
            'suggested_qty' => $suggested, 'est_cost' => $suggested * (int) $product->avg_cost,
            'confidence' => 'high', 'fallback_used' => false,
        ]);
    }

    private function backtest(Product $product, Carbon $date, string $model, ?float $wape, bool $selected = true): ForecastBacktest
    {
        return ForecastBacktest::forceCreate([
            'business_id' => $product->business_id, 'product_id' => $product->id,
            'computed_on' => $date->toDateString(), 'model' => $model,
            'window_start' => $date->copy()->subDays(28)->toDateString(),
            'window_end' => $date->copy()->subDay()->toDateString(),
            'mae' => $wape === null ? null : $wape * 10, 'wape' => $wape, 'selected' => $selected,
        ]);
    }

    private function daily(Product $product, Carbon $date, int $revenue, int $qty = 10, bool $stockout = false, bool $simulated = false): void
    {
        ProductDailySale::forceCreate([
            'business_id' => $product->business_id, 'product_id' => $product->id,
            'date' => $date->toDateString(), 'qty_sold' => $qty, 'revenue' => $revenue,
            'stockout_flag' => $stockout, 'is_simulated' => $simulated,
        ]);
    }

    public function test_from_suggestions_groups_suppliers_skips_drafts_and_uses_avg_cost(): void
    {
        $ctx = $this->businessFor('saran');
        $supplierA = $this->supplier($ctx, 'Pemasok A');
        $supplierB = $this->supplier($ctx, 'Pemasok B');
        $p1 = $this->product($ctx, 'Produk A', $supplierA, cost: 321);
        $p2 = $this->product($ctx, 'Produk B', $supplierA, cost: 654);
        $p3 = $this->product($ctx, 'Produk C', $supplierB, cost: 987);
        $p4 = $this->product($ctx, 'Tanpa pemasok', null, cost: 111);
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        foreach ([$p1, $p2, $p3, $p4] as $product) {
            $this->prediction($product, $today);
        }
        Sanctum::actingAs($ctx['user']);

        $this->postJson('/api/purchase-invoices/from-suggestions')
            ->assertCreated()->assertJsonPath('meta.skipped_no_supplier', 1)
            ->assertJsonPath('meta.skipped_already_drafted', 0);
        $this->assertSame(2, PurchaseInvoice::where('business_id', $ctx['business']->id)->count());
        $this->assertSame(2, PurchaseInvoice::where('business_id', $ctx['business']->id)->where('source', 'auto')->count());
        $this->assertDatabaseHas('purchase_invoices', [
            'business_id' => $ctx['business']->id, 'created_by' => $ctx['user']->id,
            'source' => 'auto', 'status' => 'draft',
        ]);
        $this->assertDatabaseHas('purchase_invoice_items', ['product_id' => $p1->id, 'unit_cost' => 321, 'qty' => 10]);
        $this->assertDatabaseHas('purchase_invoice_items', ['product_id' => $p2->id, 'unit_cost' => 654, 'qty' => 10]);
        $this->assertDatabaseHas('purchase_invoice_items', ['product_id' => $p3->id, 'unit_cost' => 987, 'qty' => 10]);
        $this->assertDatabaseMissing('purchase_invoice_items', ['product_id' => $p4->id]);

        $this->postJson('/api/purchase-invoices/from-suggestions')
            ->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.skipped_no_supplier', 1)
            ->assertJsonPath('meta.skipped_already_drafted', 3);

        $cashier = User::forceCreate([
            'business_id' => $ctx['business']->id, 'role' => 'cashier', 'name' => 'Kasir Saran',
            'username' => 'kasir_saran', 'password' => bcrypt('password'), 'is_active' => true,
            'must_change_pin' => false,
        ]);
        Sanctum::actingAs($cashier);
        $this->postJson('/api/purchase-invoices/from-suggestions')->assertForbidden();
    }

    public function test_auto_draft_notifies_once_per_business_day(): void
    {
        $ctx = $this->businessFor('otomatis');
        $supplier = $this->supplier($ctx, 'Pemasok');
        $product = $this->product($ctx, 'Produk', $supplier);
        $today = Carbon::parse('2026-11-13 09:00:00', 'Asia/Jakarta');
        $this->prediction($product, $today);
        Carbon::setTestNow($today);

        try {
            $this->artisan('kulak:auto-draft')->assertExitCode(0);
            $this->artisan('kulak:auto-draft')->assertExitCode(0);
        } finally {
            Carbon::setTestNow();
        }

        $this->assertSame(1, PurchaseInvoice::where('business_id', $ctx['business']->id)->count());
        $this->assertSame(1, Notification::where('business_id', $ctx['business']->id)->where('type', 'invoice.auto_draft')->count());
        $this->assertSame(1, Notification::where('business_id', $ctx['business']->id)->where('type', 'prediction.warning')->count());
    }

    public function test_abc_uses_90_day_revenue_and_threshold_boundaries(): void
    {
        $ctx = $this->businessFor('abc');
        $a = $this->product($ctx, 'A');
        $b = $this->product($ctx, 'B');
        $c = $this->product($ctx, 'C');
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $this->daily($a, $today->copy()->subDays(89), 80);
        $this->daily($b, $today->copy()->subDays(20), 15);
        $this->daily($c, $today->copy()->subDay(), 5);
        $this->daily($c, $today->copy()->subDays(100), 1000);
        foreach ([$a, $b, $c] as $product) {
            $this->prediction($product, $today);
        }
        Sanctum::actingAs($ctx['user']);

        $abc = $this->getJson('/api/abc')->assertOk()->json('data');
        $this->assertSame([80, 15, 5], array_column($abc, 'revenue'));
        $this->assertSame(['A', 'B', 'C'], array_column($abc, 'abc'));
        $predictions = $this->getJson('/api/predictions')->assertOk()->json('data');
        $classes = collect($predictions)->mapWithKeys(fn ($row) => [$row['product']['id'] => $row['abc']]);
        $this->assertSame('A', $classes[$a->id]);
        $this->assertSame('B', $classes[$b->id]);
        $this->assertSame('C', $classes[$c->id]);
        $this->getJson('/api/predictions?abc=B')->assertOk()
            ->assertJsonPath('meta.total', 1)->assertJsonPath('data.0.product.id', $b->id);
    }

    public function test_vs_actual_averages_non_stockout_days_and_skips_incomplete_windows(): void
    {
        $ctx = $this->businessFor('realisasi');
        $product = $this->product($ctx, 'Produk');
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $completeDate = $today->copy()->subDays(10);
        $incompleteDate = $today->copy()->subDay();
        $this->prediction($product, $completeDate, model: 'exp_smoothing');
        $this->prediction($product, $incompleteDate, model: 'exp_smoothing');
        for ($offset = 1; $offset <= 7; $offset++) {
            $this->daily($product, $completeDate->copy()->addDays($offset), 12000, 12, $offset === 3);
        }
        $this->daily($product, $incompleteDate->copy()->addDay(), 40000, 40);
        Sanctum::actingAs($ctx['user']);

        $response = $this->getJson('/api/predictions/vs-actual?days=14&product_id='.$product->id)
            ->assertOk()->assertJsonCount(1, 'data');
        $response->assertJsonPath('data.0.computed_on', $completeDate->toDateString())
            ->assertJsonPath('data.0.actual_daily_avg', 12)
            ->assertJsonPath('data.0.abs_error', 2);
    }

    public function test_accuracy_uses_latest_selected_backtest_orders_wape_and_isolates_businesses(): void
    {
        $ctx = $this->businessFor('akurasi');
        $p1 = $this->product($ctx, 'Satu');
        $p2 = $this->product($ctx, 'Dua');
        $other = $this->businessFor('akurasi-lain');
        $p3 = $this->product($other, 'Lain');
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $old = $today->copy()->subDays(2);
        $new = $today->copy()->subDay();
        $this->backtest($p1, $old, 'moving_average', 0.1);
        $this->prediction($p1, $old);
        $this->backtest($p1, $new, 'seasonal_naive', 0.4);
        $this->prediction($p1, $new, model: 'seasonal_naive');
        $this->backtest($p1, $new, 'exp_smoothing', 0.01, false);
        $this->backtest($p2, $new, 'exp_smoothing', 0.2);
        $this->prediction($p2, $new, model: 'exp_smoothing');
        $this->backtest($p3, $new, 'moving_average', 0.01);
        $this->prediction($p3, $new);
        Sanctum::actingAs($ctx['user']);

        $response = $this->getJson('/api/predictions/accuracy')->assertOk()->assertJsonPath('meta.avg_wape', 0.3);
        $response->assertJsonPath('data.0.product.id', $p2->id)
            ->assertJsonPath('data.0.wape', 0.2)
            ->assertJsonPath('data.1.product.id', $p1->id)
            ->assertJsonPath('data.1.wape', 0.4)
            ->assertJsonCount(2, 'data');
    }

    public function test_suggestion_filters_reject_cross_business_ids_with_not_found(): void
    {
        $a = $this->businessFor('filter-a');
        $b = $this->businessFor('filter-b');
        $foreignSupplier = $this->supplier($b, 'Milik B');
        $foreignProduct = $this->product($b, 'Produk B', $foreignSupplier);
        Sanctum::actingAs($a['user']);

        $this->postJson('/api/purchase-invoices/from-suggestions', ['product_ids' => [$foreignProduct->id]])->assertNotFound();
        $this->postJson('/api/purchase-invoices/from-suggestions', ['supplier_id' => $foreignSupplier->id])->assertNotFound();
        $this->getJson('/api/predictions?'.http_build_query(['supplier_id' => $foreignSupplier->id]))->assertNotFound();
        $this->getJson('/api/predictions/vs-actual?product_id='.$foreignProduct->id)->assertNotFound();
    }
}
