<?php

namespace App\Services;

use App\Models\Product;
use App\Models\StockMovement;
use App\Models\StockOpname;
use App\Models\StockOpnameItem;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

class StockService
{
    public function __construct(
        private StockLedgerService $ledger,
        private AuditLogger $audit,
    ) {}

    /** Mengurangi stok manual (rusak/hilang/kedaluwarsa). */
    public function adjust(User $user, array $data): StockMovement
    {
        return DB::transaction(function () use ($user, $data) {
            $product = Product::where('business_id', $user->business_id)
                ->where('id', $data['product_id'])->lockForUpdate()->firstOrFail();

            $qty = (int) $data['qty'];
            if ($product->stock_qty < $qty) {
                throw new ConflictHttpException(
                    "Stok {$product->name} hanya {$product->stock_qty}, tidak cukup untuk dikurangi {$qty}."
                );
            }

            $before = $product->stock_qty;
            $movement = $this->ledger->record($product, 'manual', -$qty, null, null, $data['reason'], $user);

            $this->audit->log('stock.adjust', $product,
                ['stock_qty' => $before],
                ['stock_qty' => $product->stock_qty, 'reason' => $data['reason']]
            );

            return $movement->load(['product:id,name,unit', 'user:id,name']);
        });
    }

    /** Stok opname: system_qty diambil saat pengiriman. */
    public function opname(User $user, array $data): StockOpname
    {
        return DB::transaction(function () use ($user, $data) {
            $items = collect($data['items']);
            $ids = $items->pluck('product_id')->map(fn ($i) => (int) $i)->unique()->sort()->values();

            $products = Product::where('business_id', $user->business_id)
                ->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get()->keyBy('id');

            // Alasan wajib bila ada selisih
            $errors = [];
            foreach ($items as $i => $it) {
                $p = $products->get((int) $it['product_id']);
                $diff = (int) $it['counted_qty'] - $p->stock_qty;
                if ($diff !== 0 && blank($it['reason'] ?? null)) {
                    $errors["items.$i.reason"] = ['Alasan wajib diisi bila ada selisih.'];
                }
            }
            if ($errors) {
                throw ValidationException::withMessages($errors);
            }

            $opname = StockOpname::create([
                'business_id' => $user->business_id,
                'user_id'     => $user->id,
                'note'        => $data['note'] ?? null,
            ]);

            $changes = [];
            foreach ($items as $it) {
                $p = $products->get((int) $it['product_id']);
                $system = $p->stock_qty;
                $counted = (int) $it['counted_qty'];
                $diff = $counted - $system;

                StockOpnameItem::create([
                    'business_id' => $user->business_id,
                    'opname_id'   => $opname->id,
                    'product_id'  => $p->id,
                    'system_qty'  => $system,
                    'counted_qty' => $counted,
                    'diff'        => $diff,
                    'reason'      => $it['reason'] ?? null,
                ]);

                if ($diff !== 0) {
                    $this->ledger->record($p, 'opname', $diff, null, $opname, $it['reason'], $user);

                    if ($diff > 0 && $p->first_stocked_at === null) {
                        $p->first_stocked_at = now(); // assignment langsung
                        $p->save();
                    }

                    $changes[] = ['product_id' => $p->id, 'system' => $system, 'counted' => $counted, 'diff' => $diff];
                }
            }

            $this->audit->log('stock.opname', $opname, null, [
                'items_count' => $items->count(),
                'changes'     => $changes,
            ]);

            return $opname->load(['user:id,name', 'items.product:id,name,unit'])->loadCount('items');
        });
    }
}
