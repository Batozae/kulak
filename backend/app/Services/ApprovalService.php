<?php

namespace App\Services;

use App\Models\ApprovalRequest;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleReturnItem;
use App\Models\Shift;
use App\Models\User;
use App\Repositories\ApprovalRequestRepository;
use App\Repositories\SaleReturnRepository;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ApprovalService
{
    public function __construct(
        private ApprovalRequestRepository $approvals,
        private SaleReturnRepository $returns,
        private ReturnAmountCalculator $calculator,
        private StockLedgerService $stockLedger,
        private CashLedgerService $cashLedger,
        private AuditLogger $auditLogger,
        private NotificationService $notifications
    ) {}

    public function approve(ApprovalRequest $approval, User $owner, ?string $note = null): ApprovalRequest
    {
        return DB::transaction(function () use ($approval, $owner, $note) {
            $approval = $this->approvals->findForUpdate($approval->id, $owner->business_id);
            if (! $approval) {
                throw new NotFoundHttpException('Pengajuan approval tidak ditemukan.');
            }
            if ($approval->status->value !== 'pending') {
                throw new ConflictHttpException('Pengajuan approval sudah diputuskan.');
            }
            $sale = Sale::where('business_id', $owner->business_id)->whereKey($approval->subject_id)->lockForUpdate()->first();
            if (! $sale) {
                throw new NotFoundHttpException('Transaksi tidak ditemukan.');
            }
            if ($sale->status !== 'completed') {
                throw new ConflictHttpException('Transaksi tidak lagi berstatus selesai.');
            }
            $sale->load('items');

            $productIds = $sale->items->pluck('product_id')->unique()->sort()->values();
            $products = Product::where('business_id', $owner->business_id)->whereIn('id', $productIds)
                ->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            if ($products->count() !== $productIds->count()) {
                throw new ConflictHttpException('Produk transaksi tidak lagi tersedia.');
            }

            $payload = $approval->payload;
            if (($payload['type'] ?? null) === 'void' && $this->returns->existsForSale($sale)) {
                throw new ConflictHttpException('Transaksi sudah memiliki pengembalian; pengajuan void tidak dapat disetujui.');
            }
            $computed = $this->calculator->calculate($sale, (string) $payload['type'], $payload['items'] ?? []);
            if ($computed['refund_amount'] !== (int) ($payload['refund_amount'] ?? -1)) {
                throw new ConflictHttpException('Nominal pengembalian berubah; ajukan ulang pengembalian.');
            }

            $shift = Shift::where('business_id', $owner->business_id)->where('user_id', $approval->requested_by)
                ->where('status', 'open')->lockForUpdate()->first();
            if ($payload['refund_method'] === 'cash') {
                if (! $shift) {
                    throw new ConflictHttpException('Kasir pengaju harus memiliki shift aktif untuk refund tunai.');
                }
                $available = $this->cashLedger->expected($shift);
                if ((int) $payload['refund_amount'] > $available) {
                    throw new ConflictHttpException('Saldo kas shift tidak mencukupi untuk refund tunai.');
                }
            }

            $saleReturn = $this->returns->create([
                'business_id' => $owner->business_id, 'sale_id' => $sale->id, 'approval_request_id' => $approval->id,
                'type' => $payload['type'], 'reason' => $payload['reason'], 'refund_amount' => $computed['refund_amount'],
                'refund_method' => $payload['refund_method'], 'shift_id' => $shift?->id,
            ]);
            foreach ($computed['items'] as $line) {
                $returnItem = SaleReturnItem::create([
                    'business_id' => $owner->business_id, 'return_id' => $saleReturn->id,
                    'sale_item_id' => $line['sale_item_id'], 'qty' => $line['qty'], 'amount' => $line['amount'],
                ]);
                $saleItem = $sale->items->firstWhere('id', $line['sale_item_id']);
                $this->stockLedger->record($products->get($saleItem->product_id), 'return', (int) $line['qty'], (int) $saleItem->cost_snapshot, $saleReturn, $payload['reason'], $owner);
            }

            if ($payload['refund_method'] === 'cash') {
                $this->cashLedger->record($shift, 'refund', $computed['refund_amount'], $payload['reason'], $saleReturn);
            }
            if ($computed['all_qty_returned']) {
                $sale->update(['status' => 'voided']);
            }
            $before = ['status' => $approval->status->value];
            $approval->update(['status' => 'approved', 'decided_by' => $owner->id, 'decided_at' => now(), 'note' => $note]);
            $approval->refresh();
            $this->auditLogger->log('approval.approve', $approval, $before, ['status' => 'approved']);
            $requester = $approval->requester ?? User::find($approval->requested_by);
            if ($requester) {
                $this->notifications->notify(
                    $requester,
                    'approval.decided',
                    'Persetujuan Disetujui',
                    "Pengajuan {$approval->type->value} untuk transaksi telah disetujui.",
                    [
                        'approval_id' => $approval->id,
                        'sale_id' => $approval->subject_id,
                        'status' => 'approved',
                    ]
                );
            }

            return $approval->refresh();
        });
    }

    public function reject(ApprovalRequest $approval, User $owner, ?string $note): ApprovalRequest
    {
        if (trim((string) $note) === '') {
            throw ValidationException::withMessages(['note' => ['Catatan wajib diisi untuk menolak pengajuan.']]);
        }

        return DB::transaction(function () use ($approval, $owner, $note) {
            $approval = $this->approvals->findForUpdate($approval->id, $owner->business_id);
            if (! $approval) {
                throw new NotFoundHttpException('Pengajuan approval tidak ditemukan.');
            }
            if ($approval->status->value !== 'pending') {
                throw new ConflictHttpException('Pengajuan approval sudah diputuskan.');
            }
            $before = ['status' => $approval->status->value];
            $approval->update(['status' => 'rejected', 'decided_by' => $owner->id, 'decided_at' => now(), 'note' => trim($note)]);
            $approval->refresh();
            $this->auditLogger->log('approval.reject', $approval, $before, ['status' => 'rejected']);
            $requester = $approval->requester ?? User::find($approval->requested_by);
            if ($requester) {
                $this->notifications->notify(
                    $requester,
                    'approval.decided',
                    'Persetujuan Ditolak',
                    "Pengajuan {$approval->type->value} untuk transaksi ditolak.",
                    [
                        'approval_id' => $approval->id,
                        'sale_id' => $approval->subject_id,
                        'status' => 'rejected',
                    ]
                );
            }

            return $approval->refresh();
        });
    }
}
