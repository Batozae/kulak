<?php

namespace App\Services;

use App\Models\CashMovement;
use App\Models\Shift;
use Illuminate\Database\Eloquent\Model;

class CashLedgerService
{
    /**
     * Catat mutasi kas untuk shift tertentu.
     */
    public function record(
        Shift $shift,
        string $type,
        int $amount,
        ?string $reason = null,
        ?Model $ref = null
    ): CashMovement {
        return CashMovement::create([
            'business_id' => $shift->business_id,
            'shift_id'    => $shift->id,
            'type'        => $type,
            'amount'      => $amount,
            'reason'      => $reason,
            'ref_type'    => $ref ? get_class($ref) : null,
            'ref_id'      => $ref?->getKey(),
        ]);
    }

    /**
     * Hitung ringkasan kas: {opening_cash, cash_sales, cash_in, cash_out, refund}.
     *
     * @return array{opening_cash: int, cash_sales: int, cash_in: int, cash_out: int, refund: int}
     */
    public function summary(Shift $shift): array
    {
        $movements = CashMovement::where('shift_id', $shift->id)
            ->selectRaw("type, SUM(amount) as total")
            ->groupBy('type')
            ->pluck('total', 'type');

        $sales  = (int) ($movements->get('sale') ?? 0);
        $in     = (int) ($movements->get('in') ?? 0);
        $out    = (int) ($movements->get('out') ?? 0);
        $refund = (int) ($movements->get('refund') ?? 0);

        return [
            'opening_cash' => (int) $shift->opening_cash,
            'cash_sales'   => $sales,
            'cash_in'      => $in,
            'cash_out'     => $out,
            'refund'       => $refund,
        ];
    }

    /**
     * Hitung expected cash = opening + sale + in - out - refund.
     */
    public function expected(Shift $shift): int
    {
        $summary = $this->summary($shift);

        return $summary['opening_cash']
            + $summary['cash_sales']
            + $summary['cash_in']
            - $summary['cash_out']
            - $summary['refund'];
    }
}
