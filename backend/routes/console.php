<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;
use App\Models\Business;
use App\Models\Product;
use App\Repositories\ProductDailySaleRepository;
use App\Services\DailySalesAggregator;
use App\Services\ForecastService;
use App\Services\RestockSuggestionService;
use App\Services\PredictionEvaluator;
use Illuminate\Support\Facades\Storage;
use Carbon\Carbon;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('kulak:aggregate-daily {--date=} {--from=}', function (DailySalesAggregator $aggregator) {
    $yesterday = Carbon::now('Asia/Jakarta')->subDay()->startOfDay();
    $end = $this->option('date')
        ? Carbon::parse($this->option('date'), 'Asia/Jakarta')->startOfDay()
        : $yesterday;
    $from = $this->option('from')
        ? Carbon::parse($this->option('from'), 'Asia/Jakarta')->startOfDay()
        : $end->copy();

    if ($end->greaterThan($yesterday) || $from->greaterThan($end)) {
        $this->error('Tanggal harus sampai kemarin dan tanggal awal tidak boleh setelah tanggal akhir.');
        return 1;
    }

    $count = 0;
    foreach (Business::query()->orderBy('id')->pluck('id') as $businessId) {
        for ($day = $from->copy(); $day->lte($end); $day->addDay()) {
            $count += $aggregator->aggregate((int) $businessId, $day);
        }
    }

    $this->info("Agregasi selesai: {$count} baris.");
    return 0;
})->purpose('Agregasi penjualan harian untuk prediksi');

Artisan::command('kulak:simulate-sales {business_id} {--days=120} {--seed=42}', function (ProductDailySaleRepository $repository) {
    $businessId = (int) $this->argument('business_id');
    $days = max(1, min((int) $this->option('days'), 3650));
    $seed = (int) $this->option('seed');
    $products = Product::where('business_id', $businessId)->where('is_active', true)->orderBy('id')->get(['id', 'sell_price']);
    if ($products->isEmpty()) {
        $this->error('Usaha tidak memiliki produk aktif.');
        return 1;
    }

    $today = Carbon::now('Asia/Jakarta')->startOfDay();
    $firstDay = $today->copy()->subDays($days);
    $written = 0;
    $unit = static function (int $seed, int $productId, string $date, string $salt): float {
        $hex = substr(hash('sha256', "{$seed}:{$productId}:{$date}:{$salt}"), 0, 13);
        return hexdec($hex) / 4503599627370496;
    };
    $newProducts = $products->sortBy(fn ($product) => hash('sha256', "{$seed}:{$product->id}:new-product"))
        ->take(2)->keyBy('id');

    foreach ($products as $product) {
        $productStart = $firstDay->copy();
        if ($newProducts->has($product->id)) {
            $recentDays = 7 + (int) floor($unit($seed, $product->id, 'new', 'days') * 8);
            $productStart = $today->copy()->subDays($recentDays);
        }

        for ($day = $productStart->copy(); $day->lt($today); $day->addDay()) {
            $date = $day->toDateString();
            if ($repository->find($businessId, $product->id, $date)?->is_simulated === false) {
                continue;
            }

            $age = max(0, $day->diffInDays($today, false));
            $base = 1 + (int) floor($unit($seed, $product->id, 'base', 'rate') * 20);
            $trend = 1 + (($days - $age) / max(1, $days) * 0.12);
            $weekFactor = in_array((int) $day->format('N'), [6, 7], true) ? 1.35 : 1.0;
            $noise = 0.65 + $unit($seed, $product->id, $date, 'noise') * 0.7;
            $qty = (int) round($base * $trend * $weekFactor * $noise);
            if ($unit($seed, $product->id, $date, 'spike') < 0.05) {
                $qty *= 2 + (int) floor($unit($seed, $product->id, $date, 'multiplier') * 2);
            }

            $weekIndex = (int) floor($age / 7);
            $stockout = $unit($seed, $product->id, (string) $weekIndex, 'outage-start') < 0.13
                && ($age % 7) < 2 + (int) floor($unit($seed, $product->id, (string) $weekIndex, 'outage-length') * 4);
            if ($stockout) {
                $qty = min($qty, (int) floor($unit($seed, $product->id, $date, 'censored') * 3));
            } elseif ($unit($seed, $product->id, $date, 'zero') < 0.03) {
                $qty = 0;
            }

            $repository->upsertSimulated([
                'business_id' => $businessId,
                'product_id' => $product->id,
                'date' => $date,
                'qty_sold' => $qty,
                'revenue' => $qty * (int) $product->sell_price,
                'stockout_flag' => $stockout,
                'is_simulated' => true,
            ]);
            $written++;
        }
    }

    $this->info("Data simulasi ditulis/diperbarui: {$written} baris.");
    return 0;
})->purpose('Mengisi data penjualan harian simulasi');

Schedule::command('kulak:aggregate-daily')->dailyAt('00:10')->timezone('Asia/Jakarta');

Artisan::command('kulak:predict {--business=} {--as-of=}', function (ForecastService $service) {
    $asOf = $this->option('as-of')
        ? Carbon::parse($this->option('as-of'), 'Asia/Jakarta')->startOfDay()
        : Carbon::now('Asia/Jakarta')->startOfDay();
    $businessOption = $this->option('business');
    if ($businessOption !== null && !Business::whereKey((int) $businessOption)->exists()) {
        $this->error('Usaha tidak ditemukan.');
        return 1;
    }

    $businessIds = $businessOption !== null
        ? [(int) $businessOption]
        : Business::query()->orderBy('id')->pluck('id')->all();
    $count = 0;
    foreach ($businessIds as $businessId) {
        $count += $service->computeBusiness((int) $businessId, $asOf);
    }

    $this->info("Prediksi diperbarui: {$count} produk.");
    return 0;
})->purpose('Menghitung prediksi restok produk');

Schedule::command('kulak:predict')->dailyAt('00:30')->timezone('Asia/Jakarta');

Artisan::command('kulak:auto-draft', function (RestockSuggestionService $suggestions) {
    $count = $suggestions->autoDraftAllBusinesses();
    $this->info("Draf faktur otomatis dibuat: {$count}.");
    return 0;
})->purpose('Membuat draf faktur otomatis dari prediksi restok');

Schedule::command('kulak:auto-draft')->dailyAt('00:45')->timezone('Asia/Jakarta');

Artisan::command('kulak:evaluate {business_id} {--test-days=28}', function (PredictionEvaluator $evaluator) {
    $businessId = (int) $this->argument('business_id');
    if (!Business::whereKey($businessId)->exists()) {
        $this->error('Usaha tidak ditemukan.');
        return 1;
    }
    $testDays = max(7, min((int) $this->option('test-days'), 365));
    $result = $evaluator->evaluate($businessId, $testDays);
    $date = Carbon::now('Asia/Jakarta')->toDateString();
    Storage::disk('local')->put(
        "evaluation/evaluation_{$businessId}_{$date}.json",
        json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
    );
    $this->table(['Model / kebijakan', 'WAPE / hari stok habis', 'Detail'], [
        ['Adaptif', $result['aggregate']['accuracy']['adaptive']['wape'] ?? '—', 'Produk lebih baik dari naif: '.$result['aggregate']['adaptive_better_than_naive_products']],
        ['Naif', $result['aggregate']['accuracy']['naive']['wape'] ?? '—', 'Produk lebih baik dari rata-rata: '.$result['aggregate']['adaptive_better_than_simple_average_products']],
        ['Rata-rata sederhana', $result['aggregate']['accuracy']['simple_average']['wape'] ?? '—', 'Produk dievaluasi: '.count($result['products'])],
        ['Ambang tetap', $result['aggregate']['policies']['fixed_threshold']['stockout_days'] ?? 0, 'Kejadian: '.($result['aggregate']['policies']['fixed_threshold']['stockout_events'] ?? 0)],
        ['Ambang adaptif', $result['aggregate']['policies']['adaptive_threshold']['stockout_days'] ?? 0, 'Kejadian: '.($result['aggregate']['policies']['adaptive_threshold']['stockout_events'] ?? 0)],
    ]);
    $this->info("Laporan disimpan: storage/app/evaluation/evaluation_{$businessId}_{$date}.json");
    return 0;
})->purpose('Mengevaluasi akurasi prediksi dan kebijakan stok');
