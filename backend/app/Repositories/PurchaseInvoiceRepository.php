<?php

namespace App\Repositories;

use App\Models\PurchaseInvoice;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class PurchaseInvoiceRepository
{
    public function paginate(int $businessId, array $f, int $perPage = 15): LengthAwarePaginator
    {
        $q = PurchaseInvoice::where('business_id', $businessId)
            ->with('supplier:id,name')->withCount('items');

        if (! empty($f['status'])) {
            $q->where('status', $f['status']);
        }
        if (! empty($f['supplier_id'])) {
            $q->where('supplier_id', $f['supplier_id']);
        }
        if (! empty($f['from'])) {
            $q->whereDate('invoice_date', '>=', $f['from']);
        }
        if (! empty($f['to'])) {
            $q->whereDate('invoice_date', '<=', $f['to']);
        }

        return $q->orderByDesc('id')->paginate($perPage);
    }

    public function find(int $id, int $businessId): ?PurchaseInvoice
    {
        return PurchaseInvoice::where('id', $id)->where('business_id', $businessId)
            ->with(['supplier:id,name', 'items.product:id,name,unit'])->withCount('items')->first();
    }

    public function draftedProductIds(int $businessId, array $productIds): array
    {
        if ($productIds === []) {
            return [];
        }

        return DB::table('purchase_invoice_items as items')
            ->join('purchase_invoices as invoices', 'invoices.id', '=', 'items.invoice_id')
            ->where('invoices.business_id', $businessId)->where('invoices.status', 'draft')
            ->whereIn('items.product_id', $productIds)->lockForUpdate()
            ->pluck('items.product_id')->unique()->map(fn ($id) => (int) $id)->all();
    }
}
