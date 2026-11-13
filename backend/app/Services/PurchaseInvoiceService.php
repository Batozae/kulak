<?php

namespace App\Services;

use App\Models\Product;
use App\Models\PurchaseInvoice;
use App\Models\PurchaseInvoiceItem;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class PurchaseInvoiceService
{
    public function __construct(
        private StockLedgerService $ledger,
        private AuditLogger $audit,
    ) {}

    public function create(User $user, array $data, string $source = 'manual'): PurchaseInvoice
    {
        return DB::transaction(function () use ($user, $data, $source) {
            $invoice = PurchaseInvoice::create([
                'business_id'  => $user->business_id,
                'supplier_id'  => $data['supplier_id'],
                'status'       => 'draft',
                'source'       => $source,
                'reference_no' => $data['reference_no'] ?? null,
                'invoice_date' => $data['invoice_date'],
                'total'        => 0,
                'created_by'   => $user->id,
            ]);

            $this->syncItems($invoice, $data['items']);

            return $invoice->refresh()->load(['supplier:id,name', 'items.product:id,name,unit'])->loadCount('items');
        });
    }

    public function update(User $user, int $id, array $data): PurchaseInvoice
    {
        return DB::transaction(function () use ($user, $id, $data) {
            $invoice = $this->lockInvoice($user, $id);
            $this->assertDraft($invoice, 'Faktur yang sudah diterima tidak dapat diubah.');

            $invoice->update([
                'supplier_id'  => $data['supplier_id'],
                'invoice_date' => $data['invoice_date'],
                'reference_no' => $data['reference_no'] ?? null,
            ]);
            $this->syncItems($invoice, $data['items']);

            return $invoice->refresh()->load(['supplier:id,name', 'items.product:id,name,unit'])->loadCount('items');
        });
    }

    public function delete(User $user, int $id): void
    {
        DB::transaction(function () use ($user, $id) {
            $invoice = $this->lockInvoice($user, $id);
            $this->assertDraft($invoice, 'Faktur yang sudah diterima tidak dapat dihapus.');
            $invoice->delete(); // item ikut terhapus (cascade)
        });
    }

    public function receive(User $user, int $id): PurchaseInvoice
    {
        return DB::transaction(function () use ($user, $id) {
            $invoice = $this->lockInvoice($user, $id);
            $this->assertDraft($invoice, 'Faktur ini sudah diterima.');

            $items = $invoice->items()->orderBy('product_id')->get();
            $products = Product::where('business_id', $user->business_id)
                ->whereIn('id', $items->pluck('product_id'))
                ->orderBy('id')->lockForUpdate()->get()->keyBy('id');

            foreach ($items as $item) {
                $p = $products->get($item->product_id);
                $oldStock = $p->stock_qty;
                $oldAvg = $p->avg_cost;

                $newAvg = (int) round(
                    ($oldStock * $oldAvg + $item->qty * $item->unit_cost) / ($oldStock + $item->qty)
                );

                $this->ledger->record($p, 'purchase', $item->qty, $item->unit_cost, $invoice, null, $user);

                // Assignment langsung (bukan mass assignment)
                $p->avg_cost = $newAvg;
                if ($p->first_stocked_at === null) {
                    $p->first_stocked_at = now();
                }
                $p->save();
            }

            $invoice->status = 'received';
            $invoice->received_at = now();
            $invoice->save();

            $this->audit->log('purchase_invoice.receive', $invoice,
                ['status' => 'draft'],
                ['status' => 'received', 'total' => $invoice->total, 'items_count' => $items->count()]
            );

            return $invoice->refresh()->load(['supplier:id,name', 'items.product:id,name,unit'])->loadCount('items');
        });
    }

    private function lockInvoice(User $user, int $id): PurchaseInvoice
    {
        $invoice = PurchaseInvoice::where('id', $id)
            ->where('business_id', $user->business_id)->lockForUpdate()->first();

        if (!$invoice) {
            throw new NotFoundHttpException('Faktur tidak ditemukan.');
        }

        return $invoice;
    }

    private function assertDraft(PurchaseInvoice $invoice, string $message): void
    {
        if ($invoice->status !== 'draft') {
            throw new ConflictHttpException($message);
        }
    }

    private function syncItems(PurchaseInvoice $invoice, array $items): void
    {
        $invoice->items()->delete();

        $total = 0;
        foreach ($items as $it) {
            PurchaseInvoiceItem::create([
                'business_id' => $invoice->business_id,
                'invoice_id'  => $invoice->id,
                'product_id'  => (int) $it['product_id'],
                'qty'         => (int) $it['qty'],
                'unit_cost'   => (int) $it['unit_cost'],
            ]);
            $total += (int) $it['qty'] * (int) $it['unit_cost'];
        }

        $invoice->total = $total;
        $invoice->save();
    }
}
