<?php

namespace App\Repositories;

use App\Enums\ReturnType;
use App\Enums\UserRole;
use App\Models\CashierPaySetting;
use App\Models\SaleReturn;
use App\Models\Shift;
use App\Models\User;
use App\Services\CashLedgerService;
use App\Services\ReportMetrics;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class ReportRepository
{
    public function getSummaryMetrics(int $businessId, Carbon $startUtc, Carbon $endUtc): ReportMetrics
    {
        $salesRow = DB::table('sales')
            ->where('business_id', $businessId)
            ->whereIn('status', ['completed', 'voided'])
            ->whereBetween('completed_at', [$startUtc, $endUtc])
            ->selectRaw("
                COALESCE(SUM(total), 0) as gross_sales,
                COALESCE(SUM(cost_total), 0) as cost_total,
                COALESCE(SUM(CASE WHEN status = 'completed' THEN discount_total ELSE 0 END), 0) as discount_total,
                COUNT(CASE WHEN status = 'completed' THEN 1 END) as transactions,
                COUNT(CASE WHEN status = 'voided' THEN 1 END) as voided_count
            ")
            ->first();

        $returnsRow = DB::table('sale_returns as sr')
            ->join('sales as s', 's.id', '=', 'sr.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->selectRaw('COALESCE(SUM(sr.refund_amount), 0) as refunds_total')
            ->first();

        $soldItemsRow = DB::table('sale_items as si')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->selectRaw('COALESCE(SUM(si.qty), 0) as sold_qty')
            ->first();

        $returnedItemsRow = DB::table('sale_return_items as sri')
            ->join('sale_items as si', 'si.id', '=', 'sri.sale_item_id')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->selectRaw('
                COALESCE(SUM(sri.qty), 0) as returned_qty,
                COALESCE(SUM(sri.qty * si.cost_snapshot), 0) as returned_cost
            ')
            ->first();

        return ReportMetrics::fromRaw(
            grossSales: (int) ($salesRow->gross_sales ?? 0),
            refundsTotal: (int) ($returnsRow->refunds_total ?? 0),
            costTotal: (int) ($salesRow->cost_total ?? 0),
            returnedCost: (int) ($returnedItemsRow->returned_cost ?? 0),
            transactions: (int) ($salesRow->transactions ?? 0),
            voidedCount: (int) ($salesRow->voided_count ?? 0),
            soldQty: (int) ($soldItemsRow->sold_qty ?? 0),
            returnedQty: (int) ($returnedItemsRow->returned_qty ?? 0),
            discountTotal: (int) ($salesRow->discount_total ?? 0),
        );
    }

    public function getPaymentsByMethod(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        $cash = (int) DB::table('sale_payments as sp')
            ->join('sales as s', 's.id', '=', 'sp.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->where('sp.method', 'cash')
            ->sum(DB::raw('sp.amount - s.change_amount'));

        $qris = (int) DB::table('sale_payments as sp')
            ->join('sales as s', 's.id', '=', 'sp.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->where('sp.method', 'qris')
            ->sum('sp.amount');

        return [
            'cash' => max(0, $cash),
            'qris' => max(0, $qris),
        ];
    }

    public function getTrendData(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        $sales = DB::table('sales')
            ->where('business_id', $businessId)
            ->whereIn('status', ['completed', 'voided'])
            ->whereBetween('completed_at', [$startUtc, $endUtc])
            ->select(['id', 'total', 'cost_total', 'discount_total', 'status', 'completed_at'])
            ->get();

        $returns = DB::table('sale_returns as sr')
            ->join('sales as s', 's.id', '=', 'sr.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->select(['sr.sale_id', 'sr.refund_amount', 's.completed_at'])
            ->get();

        $soldItems = DB::table('sale_items as si')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->select(['si.sale_id', 'si.qty', 's.completed_at'])
            ->get();

        $returnedItems = DB::table('sale_return_items as sri')
            ->join('sale_items as si', 'si.id', '=', 'sri.sale_item_id')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->selectRaw('sri.qty, (sri.qty * si.cost_snapshot) as returned_cost, s.completed_at')
            ->get();

        return [
            'sales'          => $sales,
            'returns'        => $returns,
            'sold_items'     => $soldItems,
            'returned_items' => $returnedItems,
        ];
    }

    public function getCategoryReport(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        $returnsSub = DB::table('sale_return_items as sri_inner')
            ->join('sale_items as si_inner', 'si_inner.id', '=', 'sri_inner.sale_item_id')
            ->where('sri_inner.business_id', $businessId)
            ->groupBy('sri_inner.sale_item_id')
            ->selectRaw('
                sri_inner.sale_item_id,
                SUM(sri_inner.qty) as returned_qty,
                SUM(sri_inner.amount) as returned_amount,
                SUM(sri_inner.qty * si_inner.cost_snapshot) as returned_cost
            ');

        $rows = DB::table('categories as c')
            ->join('products as p', 'p.category_id', '=', 'c.id')
            ->join('sale_items as si', 'si.product_id', '=', 'p.id')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->leftJoinSub($returnsSub, 'sri', fn ($join) => $join->on('sri.sale_item_id', '=', 'si.id'))
            ->where('c.business_id', $businessId)
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->groupBy('c.id', 'c.name')
            ->selectRaw('
                c.id as category_id,
                c.name as category_name,
                COALESCE(SUM(si.qty) - SUM(COALESCE(sri.returned_qty, 0)), 0) as qty,
                COALESCE(SUM(si.price * si.qty - si.discount) - SUM(COALESCE(sri.returned_amount, 0)), 0) as net_sales,
                COALESCE(
                    (SUM(si.price * si.qty - si.discount) - SUM(COALESCE(sri.returned_amount, 0)))
                    - (SUM(si.qty * si.cost_snapshot) - SUM(COALESCE(sri.returned_cost, 0))),
                    0
                ) as gross_profit
            ')
            ->orderByDesc('net_sales')
            ->get();

        return $rows->map(fn ($r) => [
            'category_id'   => (int) $r->category_id,
            'category_name' => (string) $r->category_name,
            'qty'           => (int) $r->qty,
            'net_sales'     => (int) $r->net_sales,
            'gross_profit'  => (int) $r->gross_profit,
        ])->all();
    }

    public function getProductsSold(
        int $businessId,
        Carbon $startUtc,
        Carbon $endUtc,
        string $sort = 'qty',
        int $limit = 20
    ): array {
        $returnsSub = DB::table('sale_return_items as sri_inner')
            ->join('sale_items as si_inner', 'si_inner.id', '=', 'sri_inner.sale_item_id')
            ->where('sri_inner.business_id', $businessId)
            ->groupBy('sri_inner.sale_item_id')
            ->selectRaw('
                sri_inner.sale_item_id,
                SUM(sri_inner.qty) as returned_qty,
                SUM(sri_inner.amount) as returned_amount,
                SUM(sri_inner.qty * si_inner.cost_snapshot) as returned_cost
            ');

        $query = DB::table('products as p')
            ->join('sale_items as si', 'si.product_id', '=', 'p.id')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->leftJoinSub($returnsSub, 'sri', fn ($join) => $join->on('sri.sale_item_id', '=', 'si.id'))
            ->where('p.business_id', $businessId)
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->groupBy('p.id', 'p.name', 'p.barcode')
            ->selectRaw('
                p.id as product_id,
                p.name,
                p.barcode,
                COALESCE(SUM(si.qty) - SUM(COALESCE(sri.returned_qty, 0)), 0) as qty,
                COALESCE(SUM(si.price * si.qty - si.discount) - SUM(COALESCE(sri.returned_amount, 0)), 0) as revenue,
                COALESCE(
                    (SUM(si.price * si.qty - si.discount) - SUM(COALESCE(sri.returned_amount, 0)))
                    - (SUM(si.qty * si.cost_snapshot) - SUM(COALESCE(sri.returned_cost, 0))),
                    0
                ) as gross_profit
            ')
            ->havingRaw('(SUM(si.qty) - SUM(COALESCE(sri.returned_qty, 0))) > 0 OR (SUM(si.price * si.qty - si.discount) - SUM(COALESCE(sri.returned_amount, 0))) > 0');

        $orderColumn = match ($sort) {
            'revenue' => 'revenue',
            'profit'  => 'gross_profit',
            default   => 'qty',
        };

        $rows = $query->orderByDesc($orderColumn)->orderBy('p.id')->limit($limit)->get();

        return $rows->map(fn ($r) => [
            'product_id'   => (int) $r->product_id,
            'name'         => (string) $r->name,
            'barcode'      => $r->barcode !== null ? (string) $r->barcode : null,
            'qty'          => (int) $r->qty,
            'revenue'      => (int) $r->revenue,
            'gross_profit' => (int) $r->gross_profit,
        ])->all();
    }

    public function getDiscountsReport(int $businessId, Carbon $startUtc, Carbon $endUtc): array
    {
        $summary = DB::table('sales')
            ->where('business_id', $businessId)
            ->where('status', 'completed')
            ->whereBetween('completed_at', [$startUtc, $endUtc])
            ->selectRaw('
                COALESCE(SUM(discount_total), 0) as total_discount,
                COUNT(CASE WHEN discount_total > 0 THEN 1 END) as discounted_transactions
            ')
            ->first();

        $totalDiscount = (int) ($summary->total_discount ?? 0);
        $discountedTransactions = (int) ($summary->discounted_transactions ?? 0);

        // 1. Line item discounts
        $lineItems = DB::table('sale_items as si')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->where('s.status', 'completed')
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->where('si.discount', '>', 0)
            ->select(['si.sale_id', 'si.promo_id', 'si.discount'])
            ->get();

        // 2. Transaction-level discounts: sales.discount_total - sum(item discounts)
        $txItemsSum = DB::table('sale_items as si')
            ->join('sales as s', 's.id', '=', 'si.sale_id')
            ->where('s.business_id', $businessId)
            ->where('s.status', 'completed')
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->groupBy('si.sale_id')
            ->selectRaw('si.sale_id, SUM(si.discount) as item_discount');

        $txSales = DB::table('sales as s')
            ->leftJoinSub($txItemsSum, 'item_sums', fn ($join) => $join->on('item_sums.sale_id', '=', 's.id'))
            ->where('s.business_id', $businessId)
            ->where('s.status', 'completed')
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->selectRaw('
                s.id as sale_id,
                s.promo_id,
                s.discount_total - COALESCE(item_sums.item_discount, 0) as tx_discount
            ')
            ->get()
            ->filter(fn ($row) => (int) $row->tx_discount > 0);

        $promoUsage = [];
        $promoSales = [];

        foreach ($lineItems as $li) {
            $key = $li->promo_id !== null ? (int) $li->promo_id : '__none__';
            $promoUsage[$key] = ($promoUsage[$key] ?? 0) + (int) $li->discount;
            $promoSales[$key][$li->sale_id] = true;
        }

        foreach ($txSales as $tx) {
            $key = $tx->promo_id !== null ? (int) $tx->promo_id : '__none__';
            $promoUsage[$key] = ($promoUsage[$key] ?? 0) + (int) $tx->tx_discount;
            $promoSales[$key][$tx->sale_id] = true;
        }

        $promoIds = array_filter(array_keys($promoUsage), fn ($k) => $k !== '__none__');
        $promosMap = DB::table('promos')
            ->where('business_id', $businessId)
            ->whereIn('id', $promoIds)
            ->pluck('name', 'id');

        $promosList = [];
        foreach ($promoUsage as $key => $amount) {
            if ($key === '__none__') {
                continue;
            }
            $promosList[] = [
                'promo_id'        => (int) $key,
                'name'            => (string) ($promosMap[$key] ?? "Promo #{$key}"),
                'transactions'    => count($promoSales[$key] ?? []),
                'discount_amount' => (int) $amount,
            ];
        }

        usort($promosList, fn ($a, $b) => $b['discount_amount'] <=> $a['discount_amount']);

        $noneAmount = (int) ($promoUsage['__none__'] ?? 0);
        $noneCount = count($promoSales['__none__'] ?? []);
        $promosList[] = [
            'promo_id'        => null,
            'name'            => 'Tanpa Promo',
            'transactions'    => $noneCount,
            'discount_amount' => $noneAmount,
        ];

        return [
            'total_discount'          => $totalDiscount,
            'discounted_transactions' => $discountedTransactions,
            'promos'                  => $promosList,
            'by_promo'                => $promosList,
        ];
    }

    public function getVoidsReport(
        int $businessId,
        Carbon $startUtc,
        Carbon $endUtc,
        int $page = 1,
        int $perPage = 15
    ): array {
        $query = SaleReturn::where('sale_returns.business_id', $businessId)
            ->whereBetween('sale_returns.created_at', [$startUtc, $endUtc])
            ->with([
                'sale',
                'approvalRequest.requester',
                'approvalRequest.decider'
            ])
            ->orderByDesc('sale_returns.created_at')
            ->orderByDesc('sale_returns.id');

        $paginator = $query->paginate($perPage, ['*'], 'page', $page);

        $items = collect($paginator->items())->map(function (SaleReturn $ret) {
            $ar = $ret->approvalRequest;
            $requester = $ar?->requester;
            $decider = $ar?->decider;

            return [
                'id'            => $ret->id,
                'invoice_no'    => $ret->sale?->invoice_no,
                'type'          => $ret->type instanceof ReturnType ? $ret->type->value : (string) $ret->type,
                'reason'        => $ret->reason,
                'refund_amount' => (int) $ret->refund_amount,
                'refund_method' => $ret->refund_method,
                'cashier'       => $requester ? [
                    'id'   => $requester->id,
                    'name' => $requester->name,
                ] : null,
                'cashier_name'  => $requester?->name,
                'decided_by'    => $decider ? [
                    'id'   => $decider->id,
                    'name' => $decider->name,
                ] : null,
                'decided_by_name' => $decider?->name,
                'requested_at'  => $ar?->created_at?->toISOString() ?? (string) $ar?->created_at,
                'decided_at'    => $ar?->decided_at?->toISOString() ?? (string) $ar?->decided_at,
                'created_at'    => $ret->created_at?->toISOString() ?? (string) $ret->created_at,
            ];
        })->all();

        $typeRows = DB::table('sale_returns')
            ->where('business_id', $businessId)
            ->whereBetween('created_at', [$startUtc, $endUtc])
            ->selectRaw('type, COUNT(*) as count, COALESCE(SUM(refund_amount), 0) as total')
            ->groupBy('type')
            ->get()
            ->keyBy('type');

        $voidCount = (int) ($typeRows['void']->count ?? 0);
        $voidTotal = (int) ($typeRows['void']->total ?? 0);
        $refundCount = (int) ($typeRows['refund']->count ?? 0);
        $refundTotal = (int) ($typeRows['refund']->total ?? 0);

        $cashierRows = DB::table('sale_returns as sr')
            ->leftJoin('approval_requests as ar', 'ar.id', '=', 'sr.approval_request_id')
            ->leftJoin('users as u', 'u.id', '=', 'ar.requested_by')
            ->where('sr.business_id', $businessId)
            ->whereBetween('sr.created_at', [$startUtc, $endUtc])
            ->groupBy('u.id', 'u.name')
            ->selectRaw('
                u.id as cashier_id,
                u.name as cashier_name,
                COUNT(sr.id) as count,
                COALESCE(SUM(sr.refund_amount), 0) as total
            ')
            ->orderByDesc('total')
            ->get();

        $byCashier = $cashierRows->map(fn ($r) => [
            'cashier_id'   => $r->cashier_id !== null ? (int) $r->cashier_id : null,
            'cashier_name' => (string) ($r->cashier_name ?? 'Tidak diketahui'),
            'count'        => (int) $r->count,
            'total'        => (int) $r->total,
        ])->all();

        $rejectedCount = (int) DB::table('approval_requests')
            ->where('business_id', $businessId)
            ->where('status', 'rejected')
            ->whereBetween('created_at', [$startUtc, $endUtc])
            ->count();

        return [
            'data' => $items,
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
                'summary'      => [
                    'total_count'    => $voidCount + $refundCount,
                    'total_amount'   => $voidTotal + $refundTotal,
                    'by_type'        => [
                        'void'   => ['count' => $voidCount, 'total' => $voidTotal],
                        'refund' => ['count' => $refundCount, 'total' => $refundTotal],
                    ],
                    'by_cashier'     => $byCashier,
                    'rejected_count' => $rejectedCount,
                ],
            ],
        ];
    }

    public function getCashReport(int $businessId, Carbon $startUtc, Carbon $endUtc, CashLedgerService $cashLedger): array
    {
        $shifts = Shift::where('business_id', $businessId)
            ->whereBetween('opened_at', [$startUtc, $endUtc])
            ->with(['user'])
            ->orderByDesc('opened_at')
            ->orderByDesc('id')
            ->get();

        $shiftData = [];
        $differenceShiftsCount = 0;
        $totalDifference = 0;

        foreach ($shifts as $shift) {
            $summary = $cashLedger->summary($shift);
            $expected = $cashLedger->expected($shift);

            $isOpen = $shift->status === 'open';
            $countedCash = $isOpen ? null : ($shift->counted_cash !== null ? (int) $shift->counted_cash : null);
            $difference = $isOpen ? null : ($shift->difference !== null ? (int) $shift->difference : ($countedCash !== null ? $countedCash - $expected : null));

            if (!$isOpen && $difference !== null && $difference !== 0) {
                $differenceShiftsCount++;
                $totalDifference += $difference;
            }

            $shiftData[] = [
                'id'            => $shift->id,
                'cashier'       => $shift->user ? [
                    'id'   => $shift->user->id,
                    'name' => $shift->user->name,
                ] : null,
                'cashier_name'  => $shift->user?->name,
                'status'        => $shift->status,
                'opened_at'     => $shift->opened_at?->toISOString() ?? (string) $shift->opened_at,
                'closed_at'     => $shift->closed_at?->toISOString() ?? (string) $shift->closed_at,
                'opening_cash'  => (int) $shift->opening_cash,
                'cash_sales'    => $summary['cash_sales'],
                'cash_in'       => $summary['cash_in'],
                'cash_out'      => $summary['cash_out'],
                'refund'        => $summary['refund'],
                'expected_cash' => $expected,
                'counted_cash'  => $countedCash,
                'difference'    => $difference,
                'close_note'    => $shift->close_note,
            ];
        }

        return [
            'data'    => $shiftData,
            'summary' => [
                'total_shifts'            => count($shiftData),
                'difference_shifts_count' => $differenceShiftsCount,
                'total_difference'        => $totalDifference,
            ],
        ];
    }

    public function getCustomersReport(
        int $businessId,
        Carbon $startUtc,
        Carbon $endUtc,
        string $sort = 'spend',
        int $limit = 20
    ): array {
        $returnsSub = DB::table('sale_returns')
            ->where('business_id', $businessId)
            ->groupBy('sale_id')
            ->selectRaw('sale_id, SUM(refund_amount) as total_refund');

        $query = DB::table('customers as c')
            ->join('sales as s', 's.customer_id', '=', 'c.id')
            ->leftJoinSub($returnsSub, 'sr', fn ($join) => $join->on('sr.sale_id', '=', 's.id'))
            ->where('c.business_id', $businessId)
            ->where('s.business_id', $businessId)
            ->whereIn('s.status', ['completed', 'voided'])
            ->whereBetween('s.completed_at', [$startUtc, $endUtc])
            ->groupBy('c.id', 'c.name', 'c.phone')
            ->selectRaw('
                c.id as customer_id,
                c.name,
                c.phone,
                COUNT(CASE WHEN s.status = \'completed\' THEN 1 END) as transactions,
                COALESCE(SUM(s.total), 0) - COALESCE(SUM(sr.total_refund), 0) as net_spend,
                MAX(CASE WHEN s.status = \'completed\' THEN s.completed_at END) as last_purchase_at
            ')
            ->havingRaw('(COUNT(CASE WHEN s.status = \'completed\' THEN 1 END)) > 0 OR (COALESCE(SUM(s.total), 0) - COALESCE(SUM(sr.total_refund), 0)) > 0');

        $orderCol = $sort === 'transactions' ? 'transactions' : 'net_spend';
        $secondaryCol = $sort === 'transactions' ? 'net_spend' : 'transactions';

        $rows = $query->orderByDesc($orderCol)
            ->orderByDesc($secondaryCol)
            ->orderBy('c.id')
            ->limit($limit)
            ->get();

        $customersList = $rows->map(function ($r) {
            $trans = (int) $r->transactions;
            $netSpend = (int) $r->net_spend;
            $avgBasket = $trans > 0 ? (int) round($netSpend / $trans) : 0;
            $lastPurchase = $r->last_purchase_at ? Carbon::parse($r->last_purchase_at)->toISOString() : null;

            return [
                'customer_id'      => (int) $r->customer_id,
                'name'             => (string) $r->name,
                'phone'            => (string) $r->phone,
                'transactions'     => $trans,
                'net_spend'        => $netSpend,
                'avg_basket'       => $avgBasket,
                'last_purchase_at' => $lastPurchase,
            ];
        })->all();

        $newCustomers = (int) DB::table('customers')
            ->where('business_id', $businessId)
            ->whereBetween('created_at', [$startUtc, $endUtc])
            ->count();

        $salesStats = DB::table('sales')
            ->where('business_id', $businessId)
            ->where('status', 'completed')
            ->whereBetween('completed_at', [$startUtc, $endUtc])
            ->selectRaw('
                COUNT(*) as total_completed,
                COUNT(CASE WHEN customer_id IS NOT NULL THEN 1 END) as with_customer
            ')
            ->first();

        $totalCompleted = (int) ($salesStats->total_completed ?? 0);
        $withCustomer = (int) ($salesStats->with_customer ?? 0);
        $customerPct = $totalCompleted > 0 ? round(($withCustomer / $totalCompleted) * 100, 2) : 0.0;

        return [
            'data'    => $customersList,
            'summary' => [
                'new_customers'             => $newCustomers,
                'customer_transactions_pct' => $customerPct,
                'total_transactions'        => $totalCompleted,
                'customer_transactions'     => $withCustomer,
            ],
        ];
    }

    public function getCommissionsReport(
        int $businessId,
        ?int $userId,
        Carbon $startUtc,
        Carbon $endUtc
    ): array {
        $shiftsQuery = Shift::query()
            ->where('business_id', $businessId)
            ->whereBetween('opened_at', [$startUtc, $endUtc]);

        if ($userId !== null) {
            $shiftsQuery->where('user_id', $userId);
        }

        $shifts = $shiftsQuery->orderBy('opened_at', 'asc')->get();
        $groupedShifts = $shifts->groupBy('user_id');

        $usersQuery = User::where('business_id', $businessId);
        if ($userId !== null) {
            $usersQuery->where('id', $userId);
        } else {
            $usersQuery->where('role', UserRole::Cashier);
        }
        $cashiers = $usersQuery->orderBy('id')->get()->keyBy('id');

        foreach ($groupedShifts as $uid => $userShifts) {
            if (!$cashiers->has($uid)) {
                $user = User::find($uid);
                if ($user) {
                    $cashiers->put($uid, $user);
                }
            }
        }

        $cashierIds = $cashiers->keys()->all();
        $paySettings = CashierPaySetting::where('business_id', $businessId)
            ->whereIn('user_id', $cashierIds)
            ->orderBy('effective_from', 'desc')
            ->orderBy('id', 'desc')
            ->get()
            ->groupBy('user_id');

        $shiftIds = $shifts->pluck('id')->all();
        $shiftOmzetMap = [];

        if (!empty($shiftIds)) {
            $returnsSub = DB::table('sale_returns')
                ->where('business_id', $businessId)
                ->groupBy('sale_id')
                ->selectRaw('sale_id, SUM(refund_amount) as total_refund');

            $salesByShift = DB::table('sales as s')
                ->leftJoinSub($returnsSub, 'sr', fn ($join) => $join->on('sr.sale_id', '=', 's.id'))
                ->where('s.business_id', $businessId)
                ->whereIn('s.shift_id', $shiftIds)
                ->whereIn('s.status', ['completed', 'voided'])
                ->groupBy('s.shift_id')
                ->selectRaw('s.shift_id, (COALESCE(SUM(s.total), 0) - COALESCE(SUM(sr.total_refund), 0)) as net_sales')
                ->get();

            foreach ($salesByShift as $row) {
                $shiftOmzetMap[$row->shift_id] = max(0, (int) $row->net_sales);
            }
        }

        $maxHours = (float) config('kulak.shift_max_hours', 12);
        $totalPayAll = 0;
        $reportData = [];

        foreach ($cashiers as $uid => $user) {
            $userShifts = $groupedShifts->get($uid, collect());
            $userSettings = $paySettings->get($uid, collect());

            $cashierHours = 0.0;
            $cashierOmzet = 0;
            $cashierWage = 0;
            $cashierCommission = 0;
            $cashierTotalPay = 0;
            $rows = [];

            foreach ($userShifts as $shift) {
                $openedAt = Carbon::parse($shift->opened_at);
                $closedAt = $shift->closed_at ? Carbon::parse($shift->closed_at) : Carbon::now('Asia/Jakarta');
                $diffMinutes = $openedAt->diffInMinutes($closedAt);

                $hours = min($maxHours, round($diffMinutes / 60, 2));

                $setting = $userSettings->first(function ($s) use ($openedAt) {
                    return Carbon::parse($s->effective_from)->lessThanOrEqualTo($openedAt);
                });

                if ($setting) {
                    $hourlyRate = (int) $setting->hourly_rate;
                    $commissionPct = (float) $setting->commission_pct;
                    $noPaySetting = false;
                } else {
                    $hourlyRate = 0;
                    $commissionPct = 0.0;
                    $noPaySetting = true;
                }

                $omzet = $shiftOmzetMap[$shift->id] ?? 0;
                $wage = (int) round($hourlyRate * $hours);
                $commission = (int) round(($commissionPct / 100.0) * $omzet);
                $totalPay = $wage + $commission;

                $cashierHours += $hours;
                $cashierOmzet += $omzet;
                $cashierWage += $wage;
                $cashierCommission += $commission;
                $cashierTotalPay += $totalPay;

                $rows[] = [
                    'shift_id'       => (int) $shift->id,
                    'opened_at'      => Carbon::parse($shift->opened_at)->toISOString(),
                    'closed_at'      => $shift->closed_at ? Carbon::parse($shift->closed_at)->toISOString() : null,
                    'hours'          => $hours,
                    'hourly_rate'    => $hourlyRate,
                    'commission_pct' => $commissionPct,
                    'omzet'          => $omzet,
                    'wage'           => $wage,
                    'commission'     => $commission,
                    'total_pay'      => $totalPay,
                    'no_pay_setting' => $noPaySetting,
                ];
            }

            $totalPayAll += $cashierTotalPay;

            $reportData[] = [
                'user' => [
                    'id'   => (int) $user->id,
                    'name' => (string) $user->name,
                ],
                'shifts'     => count($rows),
                'hours'      => round($cashierHours, 2),
                'omzet'      => $cashierOmzet,
                'wage'       => $cashierWage,
                'commission' => $cashierCommission,
                'total_pay'  => $cashierTotalPay,
                'rows'       => $rows,
            ];
        }

        return [
            'data'          => $reportData,
            'total_pay_all' => $totalPayAll,
        ];
    }
}
