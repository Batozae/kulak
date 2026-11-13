<?php

namespace App\Services;

use App\Repositories\AbcRepository;
use Carbon\Carbon;

class AbcClassifier
{
    public function __construct(private AbcRepository $repository) {}

    public function classifyBusiness(int $businessId, ?Carbon $asOf = null): array
    {
        $end = ($asOf ?? Carbon::now('Asia/Jakarta'))->copy()->timezone('Asia/Jakarta')->startOfDay();
        $start = $end->copy()->subDays(89);
        $products = $this->repository->revenueByProduct($businessId, $start, $end);
        $total = (int) $products->sum(fn ($product) => max(0, (int) $product->revenue));
        $cumulative = 0;
        $classified = [];

        foreach ($products as $product) {
            $revenue = max(0, (int) $product->revenue);
            $share = $total > 0 ? ($revenue * 100 / $total) : 0.0;
            if ($revenue === 0 || $total === 0) {
                $abc = 'C';
            } else {
                $cumulative += $share;
                $abc = $cumulative <= 80 ? 'A' : ($cumulative <= 95 ? 'B' : 'C');
            }

            $classified[(int) $product->product_id] = [
                'product_id' => (int) $product->product_id,
                'name' => $product->name,
                'revenue' => $revenue,
                'share_pct' => round($share, 2),
                'abc' => $abc,
            ];
        }

        return $classified;
    }
}
