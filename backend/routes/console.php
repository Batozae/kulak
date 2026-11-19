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

Artisan::command('kulak:evaluate {business_id} {--test-days=28} {--as-of=}', function (PredictionEvaluator $evaluator) {
    $businessId = (int) $this->argument('business_id');
    if (!Business::whereKey($businessId)->exists()) {
        $this->error('Usaha tidak ditemukan.');
        return 1;
    }
    $testDays = max(7, min((int) $this->option('test-days'), 365));
    $asOf = $this->option('as-of')
        ? Carbon::parse($this->option('as-of'), 'Asia/Jakarta')->startOfDay()
        : Carbon::now('Asia/Jakarta')->startOfDay();
    $result = $evaluator->evaluate($businessId, $testDays, $asOf);
    $date = $asOf->toDateString();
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

// ─── Dev: Seed Demo Sales ─────────────────────────────────────────────────────
Artisan::command('kulak:seed-demo-sales {business_id} {--days=14}', function (
    \App\Services\SaleService $saleService,
    \App\Services\ShiftService $shiftService,
    \App\Services\ReturnRequestService $returnService,
    \App\Services\ApprovalService $approvalService
) {
    if (app()->isProduction()) {
        $this->error('Command ini tidak boleh dijalankan di environment production.');
        return 1;
    }

    $businessId = (int) $this->argument('business_id');
    $days       = max(1, min((int) ($this->option('days') ?? 14), 365));

    $business = \App\Models\Business::find($businessId);
    if (!$business) {
        $this->error("Bisnis dengan ID {$businessId} tidak ditemukan.");
        return 1;
    }

    $cashier = \App\Models\User::where('business_id', $businessId)
        ->where('role', \App\Enums\UserRole::Cashier)
        ->where('is_active', true)
        ->where('must_change_pin', false)
        ->orderBy('id')
        ->first();
    if (!$cashier) {
        $this->error('Bisnis ini tidak memiliki kasir aktif (must_change_pin=false).');
        return 1;
    }

    $owner = \App\Models\User::where('business_id', $businessId)
        ->where('role', \App\Enums\UserRole::Owner)
        ->where('is_active', true)
        ->orderBy('id')
        ->first();
    if (!$owner) {
        $this->error('Bisnis ini tidak memiliki pemilik aktif.');
        return 1;
    }

    // Pastikan kasir punya shift open; buka bila belum ada
    $shift = \App\Models\Shift::where('business_id', $businessId)
        ->where('user_id', $cashier->id)
        ->where('status', 'open')
        ->first();
    if (!$shift) {
        $shift = $shiftService->open($cashier, ['opening_cash' => 500000]);
        $this->line("Shift dibuka: #{$shift->id} (modal Rp 500.000)");
    } else {
        $this->line("Memakai shift yang sudah ada: #{$shift->id}");
    }

    $products = \App\Models\Product::where('business_id', $businessId)
        ->where('is_active', true)
        ->orderBy('id')
        ->get();
    if ($products->isEmpty()) {
        $this->error('Tidak ada produk aktif di bisnis ini.');
        return 1;
    }

    $productList  = $products->values()->all();
    $productCount = count($productList);
    $pMap         = $products->keyBy('id');

    // Fungsi pseudo-random deterministik berbasis sha256
    $unit = static function (string ...$parts): float {
        $hex = substr(hash('sha256', implode(':', $parts)), 0, 13);
        return hexdec($hex) / 4503599627370496.0;
    };

    $tz          = 'Asia/Jakarta';
    $today       = Carbon::now($tz)->startOfDay();
    $totalSales  = 0;
    $totalRev    = 0;
    $skippedIdem = 0;
    $cashSales   = [];

    for ($dayOffset = $days - 1; $dayOffset >= 0; $dayOffset--) {
        $dayCarbon = $today->copy()->subDays($dayOffset);
        $dateStr   = $dayCarbon->toDateString();

        for ($n = 1; $n <= 5; $n++) {
            $idemKey  = "demo-{$businessId}-{$dateStr}-{$n}";
            $existing = \App\Models\Sale::where('business_id', $businessId)
                ->where('idempotency_key', $idemKey)
                ->first();

            if ($existing) {
                $skippedIdem++;
                // Kumpulkan kandidat refund/void dari run sebelumnya
                if ($existing->status === 'completed' && count($cashSales) < 3) {
                    $payment = $existing->payments()->where('method', 'cash')->first();
                    if ($payment && !$existing->returns()->exists()) {
                        $cashSales[] = $existing;
                    }
                }
                continue;
            }

            // Pilih 1–3 produk (deterministik)
            $numItems = 1 + (int) floor($unit($businessId, $dateStr, $n, 'numItems') * 3);
            $numItems = min($numItems, $productCount);

            $shuffleOrder = range(0, $productCount - 1);
            usort($shuffleOrder, fn ($a, $b) =>
                $unit($businessId, $dateStr, $n, 'pick', $a) <=> $unit($businessId, $dateStr, $n, 'pick', $b)
            );
            $selectedIndices = array_slice($shuffleOrder, 0, $numItems);

            $items = [];
            foreach ($selectedIndices as $idx) {
                /** @var \App\Models\Product $p */
                $p   = $productList[$idx];
                $qty = 1 + (int) floor($unit($businessId, $dateStr, $n, 'qty', $idx) * 3);
                $qty = min($qty, 3);
                if ($p->stock_qty <= 0) {
                    continue;
                }
                if ($p->stock_qty < $qty) {
                    $qty = $p->stock_qty;
                }
                $items[] = ['product_id' => $p->id, 'qty' => $qty];
            }
            if (empty($items)) {
                continue;
            }

            // Metode: genap → QRIS, ganjil → cash
            $method     = ($n % 2 === 0) ? 'qris' : 'cash';
            $roughTotal = 0;
            foreach ($items as $it) {
                $roughTotal += (int) ($pMap[$it['product_id']]->sell_price ?? 0) * $it['qty'];
            }

            // Buat sale pending dulu
            $sale = \Illuminate\Support\Facades\DB::transaction(fn () =>
                \App\Models\Sale::create([
                    'business_id'     => $businessId,
                    'cashier_id'      => $cashier->id,
                    'status'          => 'pending',
                    'subtotal'        => 0,
                    'discount_total'  => 0,
                    'total'           => 0,
                    'cost_total'      => 0,
                    'paid_total'      => 0,
                    'change_amount'   => 0,
                    'idempotency_key' => $idemKey,
                ])
            );

            try {
                $sale = $saleService->finalize($sale, $cashier, [
                    'method' => $method,
                    'amount' => $roughTotal,
                ], $items);
            } catch (\App\Exceptions\InsufficientStockException $e) {
                $sale->delete();
                $this->line("  Lewati {$idemKey}: stok tidak cukup ({$e->getMessage()})");
                continue;
            } catch (\Throwable $e) {
                $sale->delete();
                $this->line("  Lewati {$idemKey}: {$e->getMessage()}");
                continue;
            }

            // Mundurkan timestamps ke hari itu jam 08:00–20:00 WIB
            $hour       = 8 + (int) floor($unit($businessId, $dateStr, $n, 'hour') * 12);
            $minute     = (int) floor($unit($businessId, $dateStr, $n, 'minute') * 60);
            $saleTimeWib = $dayCarbon->copy()->setHour($hour)->setMinute($minute)->setSecond(0);
            $saleTimeUtc = $saleTimeWib->copy()->utc();

            $sale->timestamps = false;
            $sale->update([
                'completed_at' => $saleTimeUtc,
                'created_at'   => $saleTimeUtc,
                'updated_at'   => $saleTimeUtc,
            ]);
            $sale->timestamps = true;

            // Perbaharui cache stock_qty di productList agar cek stok berikutnya akurat
            foreach ($items as $it) {
                foreach ($productList as &$pRef) {
                    if ($pRef->id === $it['product_id']) {
                        $pRef->stock_qty -= $it['qty'];
                        $pMap[$pRef->id]->stock_qty -= $it['qty'];
                        break;
                    }
                }
                unset($pRef);
            }

            $totalSales++;
            $totalRev += $sale->total;

            if ($method === 'cash' && count($cashSales) < 3) {
                $cashSales[] = $sale->fresh();
            }
        }
    }

    // ─── Buat 2 refund parsial + 1 void (hanya pada transaksi tunai eligible) ─
    $eligible   = collect($cashSales)
        ->filter(fn ($s) => $s->status === 'completed' && !$s->returns()->exists())
        ->values();

    $refundCount = 0;
    $voidCount   = 0;

    foreach ($eligible->slice(0, 2) as $saleTgt) {
        try {
            $saleTgt->load('items', 'payments');
            $firstItem = $saleTgt->items->first();
            if (!$firstItem) {
                continue;
            }
            $approval = $returnService->create($saleTgt, $cashier, [
                'type'   => 'refund',
                'reason' => 'Demo refund parsial',
                'items'  => [['sale_item_id' => $firstItem->id, 'qty' => 1]],
            ]);
            $approvalService->approve($approval, $owner);
            $refundCount++;
        } catch (\Throwable $e) {
            $this->line("  Refund parsial gagal: {$e->getMessage()}");
        }
    }

    $voidTarget = $eligible->get(2);
    if ($voidTarget) {
        try {
            $voidTarget->load('items', 'payments');
            $approval = $returnService->create($voidTarget, $cashier, [
                'type'   => 'void',
                'reason' => 'Demo void penuh',
            ]);
            $approvalService->approve($approval, $owner);
            $voidCount++;
        } catch (\Throwable $e) {
            $this->line("  Void gagal: {$e->getMessage()}");
        }
    }

    $this->newLine();
    $this->info('=== Ringkasan Demo Sales ===');
    $this->table(
        ['Metrik', 'Nilai'],
        [
            ['Transaksi baru dibuat',             $totalSales],
            ['Dilewati (idempoten)',               $skippedIdem],
            ['Refund parsial disetujui',           $refundCount],
            ['Void penuh disetujui',               $voidCount],
            ['Total penjualan (Rp)',               number_format($totalRev, 0, ',', '.')],
        ]
    );

    return 0;
})->purpose('[DEV] Seed demo transaksi penjualan untuk bisnis tertentu');
