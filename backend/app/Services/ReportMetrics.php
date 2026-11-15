<?php

namespace App\Services;

class ReportMetrics
{
    public function __construct(
        public readonly int $gross_sales = 0,
        public readonly int $refunds_total = 0,
        public readonly int $net_sales = 0,
        public readonly int $cogs = 0,
        public readonly int $gross_profit = 0,
        public readonly ?float $margin_pct = null,
        public readonly int $transactions = 0,
        public readonly int $voided_count = 0,
        public readonly int $avg_basket = 0,
        public readonly int $items_sold = 0,
        public readonly int $discount_total = 0,
    ) {}

    public static function fromRaw(
        int $grossSales,
        int $refundsTotal,
        int $costTotal,
        int $returnedCost,
        int $transactions,
        int $voidedCount,
        int $soldQty,
        int $returnedQty,
        int $discountTotal,
    ): self {
        $netSales = $grossSales - $refundsTotal;
        $cogs = $costTotal - $returnedCost;
        $grossProfit = $netSales - $cogs;
        $marginPct = $netSales > 0 ? round(($grossProfit / $netSales) * 100, 2) : null;
        $avgBasket = $transactions > 0 ? (int) round($netSales / $transactions) : 0;
        $itemsSold = $soldQty - $returnedQty;

        return new self(
            gross_sales: $grossSales,
            refunds_total: $refundsTotal,
            net_sales: $netSales,
            cogs: $cogs,
            gross_profit: $grossProfit,
            margin_pct: $marginPct,
            transactions: $transactions,
            voided_count: $voidedCount,
            avg_basket: $avgBasket,
            items_sold: $itemsSold,
            discount_total: $discountTotal,
        );
    }

    public static function empty(): self
    {
        return new self();
    }

    public function toArray(): array
    {
        return [
            'gross_sales'    => $this->gross_sales,
            'refunds_total'  => $this->refunds_total,
            'net_sales'      => $this->net_sales,
            'cogs'           => $this->cogs,
            'gross_profit'   => $this->gross_profit,
            'margin_pct'     => $this->margin_pct,
            'transactions'   => $this->transactions,
            'voided_count'   => $this->voided_count,
            'avg_basket'     => $this->avg_basket,
            'items_sold'     => $this->items_sold,
            'discount_total' => $this->discount_total,
        ];
    }
}
