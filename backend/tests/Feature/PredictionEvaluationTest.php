<?php

namespace Tests\Feature;

use App\Models\Business;
use App\Models\Category;
use App\Models\ForecastBacktest;
use App\Models\Product;
use App\Models\ProductDailySale;
use App\Models\RestockPrediction;
use App\Models\Supplier;
use App\Services\ForecastService;
use App\Services\PredictionEvaluator;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PredictionEvaluationTest extends TestCase
{
    use RefreshDatabase;

    private function fixture(string $name = 'uji', int $stock = 10): array
    {
        $business = Business::forceCreate(['name' => $name]);
        $category = Category::forceCreate(['business_id' => $business->id, 'name' => 'Umum']);
        $supplier = Supplier::forceCreate(['business_id' => $business->id, 'name' => 'Pemasok', 'lead_time_days' => 2]);
        $product = Product::forceCreate([
            'business_id' => $business->id, 'category_id' => $category->id, 'supplier_id' => $supplier->id,
            'name' => 'Produk', 'sell_price' => 100, 'avg_cost' => 50, 'stock_qty' => $stock,
            'min_stock' => 5, 'target_cover_days' => 3, 'is_active' => true,
        ]);

        return compact('business', 'product');
    }

    private function series(Product $product, Carbon $asOf, int $days, int $qty = 10): void
    {
        for ($offset = $days; $offset >= 1; $offset--) {
            ProductDailySale::forceCreate([
                'business_id' => $product->business_id, 'product_id' => $product->id,
                'date' => $asOf->copy()->subDays($offset)->toDateString(), 'qty_sold' => $qty,
                'revenue' => $qty * 100, 'stockout_flag' => false, 'is_simulated' => true,
            ]);
        }
    }

    public function test_forecast_at_origin_does_not_read_later_rows(): void
    {
        $ctx = $this->fixture();
        $origin = Carbon::parse('2026-11-01', 'Asia/Jakarta');
        $this->series($ctx['product'], $origin, 56);
        $service = app(ForecastService::class);
        $before = $service->calculate($ctx['product'], $origin)['prediction'];
        $this->series($ctx['product'], $origin->copy()->addDays(28), 28, 900);
        $after = $service->calculate($ctx['product'], $origin)['prediction'];
        $this->assertSame($before, $after);
    }

    public function test_constant_series_has_zero_model_and_baseline_wape(): void
    {
        $ctx = $this->fixture();
        $asOf = Carbon::now('Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $asOf, 84);
        $result = app(PredictionEvaluator::class)->evaluate($ctx['business']->id, 28);
        $this->assertSame(0.0, $result['aggregate']['accuracy']['adaptive']['wape']);
        $this->assertSame(0.0, $result['aggregate']['accuracy']['naive']['wape']);
        $this->assertSame(0.0, $result['aggregate']['accuracy']['simple_average']['wape']);
    }

    public function test_small_policy_scenario_tracks_orders_and_stockout_days(): void
    {
        $ctx = $this->fixture(stock: 1);
        $asOf = Carbon::now('Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $asOf, 63, 1);
        $result = app(PredictionEvaluator::class)->evaluate($ctx['business']->id, 7);
        $this->assertArrayHasKey('fixed_threshold', $result['aggregate']['policies']);
        $this->assertArrayHasKey('adaptive_threshold', $result['aggregate']['policies']);
        $this->assertGreaterThan(0, $result['aggregate']['policies']['fixed_threshold']['orders']);
    }

    public function test_policy_stock_carries_across_seven_day_origins(): void
    {
        $ctx = $this->fixture(stock: 999);
        $asOf = Carbon::parse('2026-11-19', 'Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $asOf, 70, 10);
        ProductDailySale::where('product_id', $ctx['product']->id)
            ->where('date', '>=', $asOf->copy()->subDays(14)->toDateString())
            ->update(['qty_sold' => 100]);
        $result = app(PredictionEvaluator::class)->evaluate($ctx['business']->id, 14, $asOf);
        $this->assertSame(50, $result['products'][0]['initial_stock']);
        $this->assertGreaterThan(0, $result['aggregate']['policies']['fixed_threshold']['unmet_units']);
        $this->assertSame(1, $result['aggregate']['policies']['fixed_threshold']['stockout_events']);
        $this->assertSame(14, $result['parameters']['test_days']);
    }

    public function test_identical_fixed_policy_thresholds_have_identical_metrics(): void
    {
        $ctx = $this->fixture();
        $asOf = Carbon::parse('2026-11-19', 'Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $asOf, 70, 10);
        $ctx['product']->update(['min_stock' => 20]);
        $result = app(PredictionEvaluator::class)->evaluate($ctx['business']->id, 14, $asOf);
        $this->assertSame($result['products'][0]['policy']['fixed_threshold'], $result['products'][0]['policy']['fixed_matched']);
    }

    public function test_evaluate_as_of_sets_the_test_window(): void
    {
        $ctx = $this->fixture();
        $asOf = Carbon::parse('2026-11-19', 'Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $asOf, 84);
        Storage::fake('local');
        $this->artisan('kulak:evaluate', ['business_id' => $ctx['business']->id, '--test-days' => 28, '--as-of' => '2026-11-19'])->assertExitCode(0);
        $path = 'evaluation/evaluation_'.$ctx['business']->id.'_2026-11-19.json';
        $result = json_decode(Storage::disk('local')->get($path), true);
        $this->assertSame('2026-11-19', $result['parameters']['as_of_date']);
        $this->assertSame('2026-10-22', Carbon::parse($result['parameters']['as_of_date'])->subDays(28)->toDateString());
    }

    public function test_aggregate_warning_gap_uses_pooled_sum_and_count(): void
    {
        $first = $this->fixture('pertama');
        $category = Category::where('business_id', $first['business']->id)->first();
        $supplier = Supplier::where('business_id', $first['business']->id)->first();
        $secondProduct = Product::forceCreate([
            'business_id' => $first['business']->id, 'category_id' => $category->id, 'supplier_id' => $supplier->id,
            'name' => 'Produk kedua', 'sell_price' => 100, 'avg_cost' => 50, 'stock_qty' => 10,
            'min_stock' => 5, 'target_cover_days' => 3, 'is_active' => true,
        ]);
        $asOf = Carbon::parse('2026-11-19', 'Asia/Jakarta')->startOfDay();
        $this->series($first['product'], $asOf, 70, 10);
        $this->series($secondProduct, $asOf, 70, 20);
        $result = app(PredictionEvaluator::class)->evaluate($first['business']->id, 14, $asOf);
        foreach (['fixed_threshold', 'adaptive_threshold', 'fixed_matched'] as $name) {
            $perProduct = array_map(fn ($product) => $product['policy'][$name], $result['products']);
            $sum = array_sum(array_column($perProduct, 'warning_gap_sum'));
            $count = array_sum(array_column($perProduct, 'warning_gap_count'));
            $this->assertSame($count ? round($sum / $count, 2) : null, $result['aggregate']['policies'][$name]['average_warning_gap_days']);
        }
    }

    public function test_evaluation_command_does_not_write_prediction_tables_and_is_repeatable(): void
    {
        $ctx = $this->fixture();
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $today, 84);
        RestockPrediction::forceCreate([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id,
            'computed_on' => $today->toDateString(), 'model' => 'moving_average', 'daily_rate' => 10,
            'days_left' => 1, 'safety_stock' => 0, 'reorder_point' => 30, 'suggested_qty' => 20,
            'est_cost' => 1000, 'confidence' => 'high', 'fallback_used' => false,
        ]);
        ForecastBacktest::forceCreate([
            'business_id' => $ctx['business']->id, 'product_id' => $ctx['product']->id,
            'computed_on' => $today->toDateString(), 'model' => 'moving_average',
            'window_start' => $today->copy()->subDays(28)->toDateString(), 'window_end' => $today->copy()->subDay()->toDateString(),
            'mae' => 0, 'wape' => 0, 'selected' => true,
        ]);
        Storage::fake('local');
        $counts = [RestockPrediction::count(), ForecastBacktest::count()];
        $this->artisan('kulak:evaluate', ['business_id' => $ctx['business']->id, '--test-days' => 28])->assertExitCode(0);
        $path = 'evaluation/evaluation_'.$ctx['business']->id.'_'.$today->toDateString().'.json';
        $first = Storage::disk('local')->get($path);
        $this->artisan('kulak:evaluate', ['business_id' => $ctx['business']->id, '--test-days' => 28])->assertExitCode(0);
        $this->assertSame($first, Storage::disk('local')->get($path));
        $this->assertSame($counts, [RestockPrediction::count(), ForecastBacktest::count()]);
    }

    public function test_products_with_insufficient_history_are_excluded(): void
    {
        $ctx = $this->fixture();
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $this->series($ctx['product'], $today, 50);
        $result = app(PredictionEvaluator::class)->evaluate($ctx['business']->id, 28);
        $this->assertSame([], $result['products']);
        $this->assertSame($ctx['product']->id, $result['excluded_products'][0]['product_id']);
    }
}
