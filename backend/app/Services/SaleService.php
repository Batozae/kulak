<?php

namespace App\Services;

use App\Models\Business;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\Shift;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\HttpException;
use App\Exceptions\InsufficientStockException;

class SaleService
{
    public function __construct(
        private PricingService $pricing,
        private StockLedgerService $stockLedger,
        private CashLedgerService $cashLedger
    ) {}

    /**
     * Buat invoice number baru untuk bisnis: INV-YYYYMMDD-####
     */
    public function generateInvoiceNumber(int $businessId, Carbon $nowWib): string
    {
        // Kunci baris business
        Business::where('id', $businessId)->lockForUpdate()->first();

        $dateStr = $nowWib->format('Ymd');
        $prefix = "INV-{$dateStr}-";

        $lastInvoice = Sale::where('business_id', $businessId)
            ->where('invoice_no', 'like', "{$prefix}%")
            ->orderByDesc('invoice_no')
            ->value('invoice_no');

        if ($lastInvoice) {
            $lastNum = (int) substr($lastInvoice, strlen($prefix));
            $nextNum = $lastNum + 1;
        } else {
            $nextNum = 1;
        }

        return $prefix . str_pad((string) $nextNum, 4, '0', STR_PAD_LEFT);
    }

    /**
     * Finalisasi sale menjadi status completed.
     * Digunakan oleh POST /sales (completed) dan POST /sales/{id}/pay.
     *
     * @param Sale $sale
     * @param User $cashier
     * @param array{method: string, amount: int, reference?: ?string} $payment
     * @param array<int, array{product_id: int, qty: int}>|null $newItems
     * @return Sale
     */
    public function finalize(Sale $sale, User $cashier, array $payment, ?array $newItems = null): Sale
    {
        // 1. Cek shift aktif kasir
        $shift = Shift::where('business_id', $cashier->business_id)
            ->where('user_id', $cashier->id)
            ->where('status', 'open')
            ->lockForUpdate()
            ->first();

        if (!$shift) {
            throw new ConflictHttpException('Kasir harus memiliki shift aktif untuk menyelesaikan transaksi.');
        }

        // Tentukan items yang akan diproses
        if ($newItems !== null) {
            $itemsData = $newItems;
        } elseif ($sale->items()->exists()) {
            $itemsData = $sale->items->map(fn ($it) => [
                'product_id' => $it->product_id,
                'qty'        => $it->qty,
            ])->all();
        } else {
            throw new HttpException(422, 'Item transaksi tidak boleh kosong.');
        }

        // Gabungkan item produk yang sama
        $mergedItems = [];
        foreach ($itemsData as $it) {
            $pid = (int) $it['product_id'];
            $qty = (int) $it['qty'];
            if (!isset($mergedItems[$pid])) {
                $mergedItems[$pid] = 0;
            }
            $mergedItems[$pid] += $qty;
        }

        $sortedProductIds = array_keys($mergedItems);
        sort($sortedProductIds);

        // 2. Lock baris produk urut id
        $products = Product::where('business_id', $cashier->business_id)
            ->whereIn('id', $sortedProductIds)
            ->orderBy('id')
            ->lockForUpdate()
            ->get()
            ->keyBy('id');

        // Pastikan semua produk ada & aktif
        foreach ($sortedProductIds as $pid) {
            if (!$products->has($pid)) {
                throw new HttpException(422, "Produk dengan ID {$pid} tidak ditemukan.");
            }
            $p = $products->get($pid);
            if (!$p->is_active) {
                throw new HttpException(422, "Produk {$p->name} sudah tidak aktif.");
            }
        }

        // 3. Cek stok
        foreach ($sortedProductIds as $pid) {
            $requiredQty = $mergedItems[$pid];
            $p = $products->get($pid);
            if ($p->stock_qty < $requiredQty) {
                throw new InsufficientStockException((int) $pid, (int) $p->stock_qty, $p->name);
            }
        }

        // 4. Hitung harga & diskon via PricingService
        $now = now();
        $formattedItems = [];
        foreach ($mergedItems as $pid => $qty) {
            $formattedItems[] = ['product_id' => $pid, 'qty' => $qty];
        }

        $priced = $this->pricing->price($formattedItems, $now, $cashier->business_id, $products);
        $total = $priced['total'];

        // 5. Validasi Pembayaran
        $method = $payment['method'];
        $amount = (int) $payment['amount'];
        $reference = $payment['reference'] ?? null;

        if ($method === 'cash') {
            if ($amount < $total) {
                throw ValidationException::withMessages([
                    'payment.amount' => ['Nominal pembayaran tunai kurang dari total belanja.'],
                ]);
            }
            $paidTotal = $amount;
            $changeAmount = $amount - $total;
        } elseif ($method === 'qris') {
            if ($amount !== $total) {
                throw ValidationException::withMessages([
                    'payment.amount' => ['Nominal pembayaran QRIS harus sama persis dengan total belanja.'],
                ]);
            }
            $paidTotal = $amount;
            $changeAmount = 0;
        } else {
            throw ValidationException::withMessages([
                'payment.method' => ['Metode pembayaran tidak valid.'],
            ]);
        }

        // 6. Generate Invoice No (WIB = Asia/Jakarta)
        $nowWib = $now->copy()->setTimezone('Asia/Jakarta');
        $invoiceNo = $this->generateInvoiceNumber($cashier->business_id, $nowWib);

        // 7. Simpan items & update stok
        $costTotal = 0;

        // Bersihkan item lama bila update dari pending
        $sale->items()->delete();

        foreach ($priced['items'] as $line) {
            /** @var Product $p */
            $p = $line['product'];
            $qty = $line['qty'];
            $costSnapshot = (int) $p->avg_cost;
            $costTotal += ($costSnapshot * $qty);

            SaleItem::create([
                'business_id'   => $cashier->business_id,
                'sale_id'       => $sale->id,
                'product_id'    => $p->id,
                'name_snapshot' => $p->name,
                'qty'           => $qty,
                'price'         => $line['price'],
                'cost_snapshot' => $costSnapshot,
                'discount'      => $line['discount'],
                'promo_id'      => $line['promo_id'],
            ]);

            // Potong stok via StockLedgerService
            $this->stockLedger->record(
                lockedProduct: $p,
                type: 'sale',
                qtyChange: -$qty,
                unitCost: $costSnapshot,
                ref: $sale,
                reason: "Penjualan {$invoiceNo}",
                user: $cashier
            );
        }

        // 8. Catat SalePayment
        $sale->payments()->delete();
        SalePayment::create([
            'business_id' => $cashier->business_id,
            'sale_id'     => $sale->id,
            'method'      => $method,
            'amount'      => $amount,
            'reference'   => $reference,
        ]);

        // 9. Jika pembayaran cash, catat ke CashLedgerService
        if ($method === 'cash') {
            $this->cashLedger->record(
                shift: $shift,
                type: 'sale',
                amount: $total,
                reason: "Penjualan {$invoiceNo}",
                ref: $sale
            );
        }

        // 10. Update Sale
        $sale->update([
            'shift_id'       => $shift->id,
            'cashier_id'     => $cashier->id,
            'promo_id'       => $priced['transaction_promo_id'],
            'invoice_no'     => $invoiceNo,
            'status'         => 'completed',
            'subtotal'       => $priced['subtotal'],
            'discount_total' => $priced['discount_total'],
            'total'          => $total,
            'cost_total'     => $costTotal,
            'paid_total'     => $paidTotal,
            'change_amount'  => $changeAmount,
            'completed_at'   => $now,
        ]);

        return $sale->refresh();
    }
}
