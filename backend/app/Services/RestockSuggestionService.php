<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\Business;
use App\Models\Product;
use App\Models\Supplier;
use App\Models\User;
use App\Repositories\PurchaseInvoiceRepository;
use App\Repositories\RestockPredictionRepository;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class RestockSuggestionService
{
    public function __construct(
        private RestockPredictionRepository $predictions,
        private PurchaseInvoiceRepository $invoices,
        private PurchaseInvoiceService $invoiceService,
        private NotificationService $notifications,
    ) {}

    public function draft(User $user, array $filters = []): array
    {
        $businessId = (int) $user->business_id;
        $this->assertFiltersBelongToBusiness($businessId, $filters);

        return DB::transaction(function () use ($user, $businessId, $filters) {
            $candidates = $this->predictions->latestDraftCandidates($businessId, $filters);
            $productIds = $candidates->pluck('product_id')->map(fn ($id) => (int) $id)->all();
            $products = Product::where('business_id', $businessId)->whereIn('id', $productIds)
                ->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            $drafted = $this->invoices->draftedProductIds($businessId, $productIds);
            $draftedSet = array_fill_keys($drafted, true);
            $groups = [];
            $skippedNoSupplier = 0;
            $skippedAlreadyDrafted = 0;

            foreach ($candidates as $prediction) {
                $product = $products->get($prediction->product_id);
                if (! $product || ! $product->is_active || (int) $product->stock_qty > (int) $prediction->reorder_point
                    || (int) $prediction->suggested_qty <= 0) {
                    continue;
                }
                if (! $product->supplier_id) {
                    $skippedNoSupplier++;

                    continue;
                }
                if (isset($draftedSet[(int) $product->id])) {
                    $skippedAlreadyDrafted++;

                    continue;
                }

                $groups[(int) $product->supplier_id][] = [
                    'product_id' => (int) $product->id,
                    'qty' => (int) $prediction->suggested_qty,
                    'unit_cost' => (int) $product->avg_cost,
                ];
            }

            $created = [];
            $invoiceDate = Carbon::now('Asia/Jakarta')->toDateString();
            foreach ($groups as $supplierId => $items) {
                $created[] = $this->invoiceService->create($user, [
                    'supplier_id' => $supplierId,
                    'invoice_date' => $invoiceDate,
                    'items' => $items,
                ], 'auto');
            }

            return [
                'invoices' => $created,
                'skipped_no_supplier' => $skippedNoSupplier,
                'skipped_already_drafted' => $skippedAlreadyDrafted,
            ];
        });
    }

    public function autoDraftAllBusinesses(): int
    {
        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $totalCreated = 0;
        foreach (Business::query()->orderBy('id')->pluck('id') as $businessId) {
            $businessId = (int) $businessId;
            $owner = User::where('business_id', $businessId)->where('role', UserRole::Owner)
                ->where('is_active', true)->orderBy('id')->first();
            if (! $owner) {
                continue;
            }

            $needsRestock = $this->predictions->needsRestockCount($businessId);
            $result = $this->draft($owner);
            $created = $result['invoices'];
            $totalCreated += count($created);

            if ($created !== []) {
                $this->notifications->notifyOwners(
                    $businessId,
                    'invoice.auto_draft',
                    'Draf faktur otomatis dibuat',
                    count($created).' draf faktur dibuat dari saran restok.',
                    ['invoice_ids' => array_map(fn ($invoice) => $invoice->id, $created)],
                );
            }
            if ($needsRestock > 0) {
                $this->notifications->notifyOwnersOncePerDay(
                    $businessId,
                    'prediction.warning',
                    'Peringatan prediksi restok',
                    $needsRestock.' produk perlu restok.',
                    $today,
                    ['count' => $needsRestock],
                );
            }
        }

        return $totalCreated;
    }

    private function assertFiltersBelongToBusiness(int $businessId, array $filters): void
    {
        if (isset($filters['supplier_id']) && ! Supplier::where('business_id', $businessId)->whereKey($filters['supplier_id'])->exists()) {
            throw new NotFoundHttpException('Pemasok tidak ditemukan.');
        }
        if (isset($filters['product_ids'])) {
            $ids = array_map('intval', $filters['product_ids']);
            $count = Product::where('business_id', $businessId)->whereIn('id', $ids)->count();
            if ($count !== count(array_unique($ids))) {
                throw new NotFoundHttpException('Produk tidak ditemukan.');
            }
        }
    }
}
