<?php

namespace App\Services;

use App\Models\Sale;
use App\Repositories\SaleReturnRepository;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

class ReturnAmountCalculator
{
    public function __construct(private SaleReturnRepository $returns) {}

    /** @param array<int, array{sale_item_id:int, qty:int}> $requestedItems */
    public function calculate(Sale $sale, string $type, array $requestedItems): array
    {
        $saleItems = $sale->items->keyBy('id');
        $returnedQty = $this->returns->returnedQtyBySaleItem($sale);
        $returnedTotal = $this->returns->returnedAmountForSale($sale);
        $lineNet = [];
        $netTotal = 0;
        foreach ($saleItems as $item) {
            $lineNet[$item->id] = max(0, (int) $item->price * (int) $item->qty - (int) $item->discount);
            $netTotal += $lineNet[$item->id];
        }

        $transactionDiscount = (int) $sale->discount_total - $saleItems->sum('discount');
        $itemRows = [];
        $refundableNet = 0;
        foreach ($requestedItems as $requested) {
            $item = $saleItems->get((int) $requested['sale_item_id']);
            $qty = (int) $requested['qty'];
            if (! $item || $qty < 1) {
                throw ValidationException::withMessages(['items' => ['Item pengembalian tidak valid.']]);
            }
            $alreadyQty = (int) $returnedQty->get($item->id, 0);
            $remainingQty = (int) $item->qty - $alreadyQty;
            if ($qty > $remainingQty) {
                throw new ConflictHttpException('Jumlah pengembalian melebihi sisa jumlah item.');
            }
            $refundableNet += intdiv($lineNet[$item->id] * $qty, (int) $item->qty);
            $itemRows[] = ['item' => $item, 'qty' => $qty, 'already_qty' => $alreadyQty];
        }

        if ($type === 'void') {
            foreach ($itemRows as $row) {
                if ($row['qty'] !== (int) $row['item']->qty - $row['already_qty']) {
                    throw new ConflictHttpException('Void harus mengembalikan seluruh item yang tersisa.');
                }
            }
        }

        $transactionShare = $netTotal > 0 ? intdiv($transactionDiscount * $refundableNet, $netTotal) : 0;
        $remainingByItem = [];
        $allQtyReturned = true;
        foreach ($saleItems as $item) {
            $remainingByItem[$item->id] = $lineNet[$item->id] - $this->returns->returnedAmountForItem($item);
            $qtyForItem = 0;
            foreach ($itemRows as $row) {
                if ($row['item']->id === $item->id) {
                    $qtyForItem += $row['qty'];
                }
            }
            if ((int) $returnedQty->get($item->id, 0) + $qtyForItem < (int) $item->qty) {
                $allQtyReturned = false;
            }
        }

        $amounts = [];
        $allocated = 0;
        foreach ($itemRows as $row) {
            $item = $row['item'];
            $fullLine = (int) $item->qty <= $row['qty'] + $row['already_qty'];
            $base = $fullLine
                ? max(0, $remainingByItem[$item->id])
                : intdiv($lineNet[$item->id] * $row['qty'], (int) $item->qty);
            $share = $refundableNet > 0 ? intdiv($transactionShare * ($lineNet[$item->id] * $row['qty']), $refundableNet) : 0;
            $amount = max(0, $base - $share);
            $amounts[] = ['sale_item_id' => $item->id, 'qty' => $row['qty'], 'amount' => $amount];
            $allocated += $amount;
        }

        $amount = array_sum(array_column($amounts, 'amount'));
        if ($type === 'void' || $allQtyReturned) {
            $amount = (int) $sale->total - $returnedTotal;
            if ($amounts !== []) {
                $amounts[array_key_last($amounts)]['amount'] += $amount - $allocated;
            }
        }
        if ($amount < 0 || $returnedTotal + $amount > (int) $sale->total) {
            throw new ConflictHttpException('Nominal pengembalian melebihi sisa nilai transaksi.');
        }

        return ['items' => $amounts, 'refund_amount' => $amount, 'all_qty_returned' => $allQtyReturned];
    }
}
