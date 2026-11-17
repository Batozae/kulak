<?php

namespace App\Services;

use App\Repositories\AttendanceRepository;
use App\Repositories\ReportRepository;
use Carbon\Carbon;

class ReportService
{
    public function __construct(
        private ReportRepository $reportRepo,
        private CashLedgerService $cashLedger,
        private AttendanceRepository $attendanceRepo
    ) {}

    public function getSummary(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        $metrics = $this->reportRepo->getSummaryMetrics($businessId, $startUtc, $endUtc);
        $byMethod = $this->reportRepo->getPaymentsByMethod($businessId, $startUtc, $endUtc);

        return array_merge($metrics->toArray(), [
            'by_method' => $byMethod,
        ]);
    }

    public function getComparison(
        int $businessId,
        Carbon $fromCarbon,
        Carbon $toCarbon,
        int $days,
    ): array {
        $prevToCarbon = $fromCarbon->copy()->subDay();
        $prevFromCarbon = $prevToCarbon->copy()->subDays($days - 1);

        $startUtc = $fromCarbon->copy()->utc();
        $endUtc = $toCarbon->copy()->endOfDay()->utc();

        $prevStartUtc = $prevFromCarbon->copy()->utc();
        $prevEndUtc = $prevToCarbon->copy()->endOfDay()->utc();

        $currentMetrics = $this->reportRepo->getSummaryMetrics($businessId, $startUtc, $endUtc);
        $prevMetrics = $this->reportRepo->getSummaryMetrics($businessId, $prevStartUtc, $prevEndUtc);

        $deltaFields = ['net_sales', 'gross_profit', 'transactions', 'items_sold'];
        $delta = [];

        foreach ($deltaFields as $field) {
            $cur = (int) $currentMetrics->$field;
            $prev = (int) $prevMetrics->$field;
            $abs = $cur - $prev;
            $pct = $prev !== 0 ? round((($cur - $prev) / $prev) * 100, 2) : null;

            $delta[] = [
                'field' => $field,
                'abs'   => $abs,
                'pct'   => $pct,
            ];
        }

        return [
            'current' => array_merge([
                'from' => $fromCarbon->toDateString(),
                'to'   => $toCarbon->toDateString(),
            ], $currentMetrics->toArray()),
            'previous' => array_merge([
                'from' => $prevFromCarbon->toDateString(),
                'to'   => $prevToCarbon->toDateString(),
            ], $prevMetrics->toArray()),
            'delta' => $delta,
        ];
    }

    public function getTrend(
        int $businessId,
        Carbon $fromCarbon,
        Carbon $toCarbon,
        Carbon $startUtc,
        Carbon $endUtc,
        string $granularity = 'day'
    ): array {
        $raw = $this->reportRepo->getTrendData($businessId, $startUtc, $endUtc);

        $bucketKeyFor = function (string $completedAt) use ($granularity): string {
            $dt = Carbon::parse($completedAt)->timezone('Asia/Jakarta');
            return match ($granularity) {
                'day'   => $dt->format('Y-m-d'),
                'week'  => $dt->format('o-\WW'),
                'month' => $dt->format('Y-m'),
            };
        };

        // Group sales
        $salesByBucket = [];
        foreach ($raw['sales'] as $sale) {
            $key = $bucketKeyFor($sale->completed_at);
            $salesByBucket[$key][] = $sale;
        }

        // Group returns
        $returnsByBucket = [];
        foreach ($raw['returns'] as $ret) {
            $key = $bucketKeyFor($ret->completed_at);
            $returnsByBucket[$key][] = $ret;
        }

        // Group sold items
        $soldByBucket = [];
        foreach ($raw['sold_items'] as $item) {
            $key = $bucketKeyFor($item->completed_at);
            $soldByBucket[$key][] = $item;
        }

        // Group returned items
        $returnedByBucket = [];
        foreach ($raw['returned_items'] as $retItem) {
            $key = $bucketKeyFor($retItem->completed_at);
            $returnedByBucket[$key][] = $retItem;
        }

        // Build complete time series
        $series = [];
        $cursor = match ($granularity) {
            'day'   => $fromCarbon->copy()->startOfDay(),
            'week'  => $fromCarbon->copy()->startOfWeek(Carbon::MONDAY)->startOfDay(),
            'month' => $fromCarbon->copy()->startOfMonth()->startOfDay(),
        };

        $endBoundary = $toCarbon->copy()->endOfDay();

        while ($cursor->lte($endBoundary)) {
            $bucketKey = match ($granularity) {
                'day'   => $cursor->format('Y-m-d'),
                'week'  => $cursor->format('o-\WW'),
                'month' => $cursor->format('Y-m'),
            };

            $bucketSales = $salesByBucket[$bucketKey] ?? [];
            $bucketReturns = $returnsByBucket[$bucketKey] ?? [];
            $bucketSold = $soldByBucket[$bucketKey] ?? [];
            $bucketReturned = $returnedByBucket[$bucketKey] ?? [];

            $grossSales = 0;
            $costTotal = 0;
            $discountTotal = 0;
            $transactions = 0;
            $voidedCount = 0;

            foreach ($bucketSales as $s) {
                $grossSales += (int) $s->total;
                $costTotal += (int) $s->cost_total;
                if ($s->status === 'completed') {
                    $transactions++;
                    $discountTotal += (int) $s->discount_total;
                } elseif ($s->status === 'voided') {
                    $voidedCount++;
                }
            }

            $refundsTotal = 0;
            foreach ($bucketReturns as $r) {
                $refundsTotal += (int) $r->refund_amount;
            }

            $soldQty = 0;
            foreach ($bucketSold as $si) {
                $soldQty += (int) $si->qty;
            }

            $returnedQty = 0;
            $returnedCost = 0;
            foreach ($bucketReturned as $ri) {
                $returnedQty += (int) $ri->qty;
                $returnedCost += (int) $ri->returned_cost;
            }

            $metrics = ReportMetrics::fromRaw(
                grossSales: $grossSales,
                refundsTotal: $refundsTotal,
                costTotal: $costTotal,
                returnedCost: $returnedCost,
                transactions: $transactions,
                voidedCount: $voidedCount,
                soldQty: $soldQty,
                returnedQty: $returnedQty,
                discountTotal: $discountTotal,
            );

            $item = array_merge(['bucket' => $bucketKey], $metrics->toArray());

            if ($granularity === 'week') {
                $item['start_date'] = $cursor->toDateString();
                $item['end_date'] = $cursor->copy()->endOfWeek(Carbon::SUNDAY)->toDateString();
            } elseif ($granularity === 'month') {
                $item['start_date'] = $cursor->toDateString();
                $item['end_date'] = $cursor->copy()->endOfMonth()->toDateString();
            }

            $series[] = $item;

            // Increment cursor
            match ($granularity) {
                'day'   => $cursor->addDay(),
                'week'  => $cursor->addWeek(),
                'month' => $cursor->addMonth(),
            };
        }

        return $series;
    }

    public function getByCategory(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        return $this->reportRepo->getCategoryReport($businessId, $startUtc, $endUtc);
    }

    public function getProductsSold(
        int $businessId,
        Carbon $startUtc,
        Carbon $endUtc,
        string $sort = 'qty',
        int $limit = 20
    ): array {
        return $this->reportRepo->getProductsSold($businessId, $startUtc, $endUtc, $sort, $limit);
    }

    public function getDiscounts(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        return $this->reportRepo->getDiscountsReport($businessId, $startUtc, $endUtc);
    }

    public function getVoids(int $businessId, Carbon $startUtc, Carbon $endUtc, int $page = 1, int $perPage = 15): array
    {
        return $this->reportRepo->getVoidsReport($businessId, $startUtc, $endUtc, $page, $perPage);
    }

    public function getCash(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        return $this->reportRepo->getCashReport($businessId, $startUtc, $endUtc, $this->cashLedger);
    }

    public function getCustomers(
        int $businessId,
        Carbon $startUtc,
        Carbon $endUtc,
        string $sort = 'spend',
        int $limit = 20
    ): array {
        return $this->reportRepo->getCustomersReport($businessId, $startUtc, $endUtc, $sort, $limit);
    }

    public function getAttendanceReport(
        int $businessId,
        ?int $userId,
        Carbon $startUtc,
        Carbon $endUtc
    ): array {
        return $this->attendanceRepo->getAttendanceReport($businessId, $userId, $startUtc, $endUtc);
    }

    public function getCommissionsReport(
        int $businessId,
        ?int $userId,
        Carbon $startUtc,
        Carbon $endUtc
    ): array {
        return $this->reportRepo->getCommissionsReport($businessId, $userId, $startUtc, $endUtc);
    }
}
