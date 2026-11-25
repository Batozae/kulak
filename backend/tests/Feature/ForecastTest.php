<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\Category;
use App\Models\ForecastBacktest;
use App\Models\Product;
use App\Models\ProductDailySale;
use App\Models\RestockPrediction;
use App\Models\Supplier;
use App\Models\User;
use App\Services\ForecastService;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ForecastTest extends TestCase
{
    use RefreshDatabase;

    private function productFor(string $tag, int $stock = 5, string $role = 'owner', int $lead = 3, int $cover = 7): array
    {
        $business = Business::forceCreate(['name' => "Toko $tag"]);
        $user = User::forceCreate([
            'business_id' => $business->id, 'role' => $role, 'name' => "User $tag",
            'email' => $role === 'owner' ? "$tag@kulak.test" : null,
            'username' => $role === 'cashier' ? "kasir_$tag" : null,
            'password' => bcrypt('password'), 'is_active' => true, 'must_change_pin' => false,
        ]);
        $category = Category::forceCreate(['business_id' => $business->id, 'name' => 'Umum']);
        $supplier = Supplier::forceCreate([
            'business_id' => $business->id, 'name' => "Supplier $tag", 'lead_time_days' => $lead,
        ]);
        $product = Product::forceCreate([
            'business_id' => $business->id, 'category_id' => $category->id, 'supplier_id' => $supplier->id,
            'name' => "Produk $tag", 'sell_price' => 1000, 'avg_cost' => 500, 'stock_qty' => $stock,
            'min_stock' => 0, 'target_cover_days' => $cover, 'is_active' => true,
        ]);

        return compact('business', 'user', 'category', 'supplier', 'product');
    }

    private function daily(array $ctx, Carbon $date, int $qty, bool $stockout = false): void
    {
        ProductDailySale::forceCreate([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id,
            'date' => $date->toDateString(), 'qty_sold' => $qty, 'revenue' => $qty * 1000,
            'stockout_flag' => $stockout, 'is_simulated' => false,
        ]);
    }

    private function series(array $ctx, Carbon $asOf, int $days, callable $qtyForDate): void
    {
        for ($offset = $days; $offset >= 1; $offset--) {
            $date = $asOf->copy()->subDays($offset);
            [$qty, $stockout] = $qtyForDate($date, $offset);
            $this->daily($ctx, $date, $qty, $stockout);
        }
    }

    public function test_new_product_uses_simple_rule_and_ignores_stockouts_and_future_rows(): void
    {
        $ctx = $this->productFor('baru');
        $asOf = Carbon::parse('2026-11-13', 'Asia/Jakarta');
        $this->series($ctx, $asOf, 13, fn ($date, $offset) => [$offset === 5 ? 900 : 10, $offset === 5]);
        $this->daily($ctx, $asOf, 9000);
        $this->daily($ctx, $asOf->copy()->addDay(), 9000);

        $prediction = app(ForecastService::class)->compute($ctx['product'], $asOf);

        $this->assertSame('simple_rule', $prediction->model);
        $this->assertTrue($prediction->fallback_used);
        $this->assertSame('10.0000', $prediction->daily_rate);
        $this->assertSame('low', $prediction->confidence);
        $this->assertSame(0, ForecastBacktest::where('product_id', $ctx['product']->id)->count());
    }

    public function test_constant_series_produces_expected_reorder_and_cost_values(): void
    {
        $ctx = $this->productFor('konstan', stock: 5, lead: 3, cover: 7);
        $asOf = Carbon::parse('2026-11-13', 'Asia/Jakarta');
        $this->series($ctx, $asOf, 56, fn () => [10, false]);

        $prediction = app(ForecastService::class)->compute($ctx['product'], $asOf);

        $this->assertSame('moving_average', $prediction->model);
        $this->assertSame(30, $prediction->reorder_point);
        $this->assertSame(95, $prediction->suggested_qty);
        $this->assertSame(47500, $prediction->est_cost);
        $this->assertSame(0, $prediction->safety_stock);
    }

    public function test_stockout_days_do_not_contribute_to_backtest_errors(): void
    {
        $ctx = $this->productFor('stockout');
        $asOf = Carbon::parse('2026-11-13', 'Asia/Jakarta');
        $this->series($ctx, $asOf, 56, fn ($date, $offset) => [$offset <= 28 ? 999 : 10, $offset <= 28]);

        app(ForecastService::class)->compute($ctx['product'], $asOf);

        $this->assertSame(3, ForecastBacktest::where('product_id', $ctx['product']->id)->count());
        $this->assertSame(0, ForecastBacktest::where('product_id', $ctx['product']->id)->whereNotNull('mae')->count());
        $this->assertSame(0, ForecastBacktest::where('product_id', $ctx['product']->id)->whereNotNull('wape')->count());
    }

    public function test_weekly_seasonality_wins_rolling_backtest(): void
    {
        $ctx = $this->productFor('musiman');
        $asOf = Carbon::now('Asia/Jakarta')->startOfDay();
        $weekly = [1, 2, 3, 4, 5, 16, 24];
        $this->series($ctx, $asOf, 56, fn (Carbon $date) => [$weekly[$date->dayOfWeekIso - 1], false]);

        app(ForecastService::class)->compute($ctx['product'], $asOf);

        $selected = ForecastBacktest::where('product_id', $ctx['product']->id)->where('selected', true)->first();
        $this->assertSame('seasonal_naive', $selected->model);
        $this->assertSame(3, ForecastBacktest::where('product_id', $ctx['product']->id)->count());
    }

    public function test_recompute_upserts_predictions_and_backtests(): void
    {
        $ctx = $this->productFor('ulang');
        $asOf = Carbon::parse('2026-11-13', 'Asia/Jakarta');
        $this->series($ctx, $asOf, 56, fn () => [10, false]);
        Sanctum::actingAs($ctx['user']);

        $this->postJson('/api/predictions/recompute')->assertOk()->assertJsonPath('data.count', 1);
        $this->postJson('/api/predictions/recompute')->assertOk()->assertJsonPath('data.count', 1);

        $this->assertSame(1, RestockPrediction::where('product_id', $ctx['product']->id)->count());
        $this->assertSame(3, ForecastBacktest::where('product_id', $ctx['product']->id)->count());
    }

    public function test_prediction_routes_enforce_owner_business_scope_and_restock_filter(): void
    {
        $a = $this->productFor('a', stock: 5);
        $b = $this->productFor('b', stock: 100);
        $asOf = Carbon::parse('2026-11-13', 'Asia/Jakarta');
        $this->series($a, $asOf, 56, fn () => [10, false]);
        $this->series($b, $asOf, 56, fn () => [10, false]);
        app(ForecastService::class)->compute($a['product'], $asOf);
        app(ForecastService::class)->compute($b['product'], $asOf);

        Sanctum::actingAs($a['user']);
        $this->getJson('/api/predictions?needs_restock=1')
            ->assertOk()->assertJsonPath('data.0.product.id', $a['product']->id)
            ->assertJsonPath('data.0.needs_restock', true)
            ->assertJsonPath('meta.total', 1);
        $this->getJson('/api/predictions/'.$b['product']->id)->assertNotFound();

        $cashier = $this->productFor('kasir', role: 'cashier');
        Sanctum::actingAs($cashier['user']);
        $this->getJson('/api/predictions')->assertForbidden();
        $this->postJson('/api/predictions/recompute')->assertForbidden();
    }
}
