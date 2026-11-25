<?php

namespace App\Services;

use App\Models\Sale;
use App\Models\User;
use App\Repositories\ApprovalRequestRepository;
use App\Repositories\SaleReturnRepository;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ReturnRequestService
{
    public function __construct(
        private ApprovalRequestRepository $approvals,
        private SaleReturnRepository $returns,
        private ReturnAmountCalculator $calculator,
        private NotificationService $notifications
    ) {}

    public function create(Sale $sale, User $user, array $data)
    {
        return DB::transaction(function () use ($sale, $user, $data) {
            $sale = Sale::where('business_id', $user->business_id)->whereKey($sale->id)->lockForUpdate()->first();
            if (! $sale || (int) $sale->cashier_id !== (int) $user->id) {
                throw new NotFoundHttpException('Transaksi tidak ditemukan.');
            }
            if ($sale->status !== 'completed') {
                throw new ConflictHttpException('Hanya transaksi selesai yang dapat dikembalikan.');
            }
            if ($this->approvals->pendingForSale($sale)) {
                throw new ConflictHttpException('Sudah ada pengajuan pengembalian yang menunggu persetujuan.');
            }

            $type = (string) ($data['type'] ?? '');
            if (! in_array($type, ['void', 'refund'], true)) {
                throw ValidationException::withMessages(['type' => ['Jenis pengembalian tidak valid.']]);
            }
            if ($type === 'void' && $this->returns->existsForSale($sale)) {
                throw new ConflictHttpException('Transaksi sudah memiliki pengembalian; ajukan refund.');
            }
            $items = $data['items'] ?? [];
            if ($type === 'void') {
                $items = $sale->items->map(fn ($item) => ['sale_item_id' => $item->id, 'qty' => $item->qty])->all();
            } elseif ($items === []) {
                throw ValidationException::withMessages(['items' => ['Item refund wajib diisi.']]);
            }
            $payment = $sale->payments()->first();
            if (! $payment) {
                throw new ConflictHttpException('Metode pembayaran transaksi tidak ditemukan.');
            }
            $computed = $this->calculator->calculate($sale->load('items'), $type, $items);
            $payload = [
                'type' => $type,
                'reason' => trim((string) ($data['reason'] ?? '')),
                'items' => $computed['items'],
                'refund_amount' => $computed['refund_amount'],
                'refund_method' => $payment->method,
            ];
            $approval = $this->approvals->create([
                'business_id' => $user->business_id, 'type' => $type, 'requested_by' => $user->id,
                'status' => 'pending', 'subject_type' => Sale::class, 'subject_id' => $sale->id, 'payload' => $payload,
            ]);
            $this->notifications->notifyOwners(
                $user->business_id,
                'approval.requested',
                'Pengajuan Persetujuan',
                "Kasir {$user->name} mengajukan {$type} untuk transaksi.",
                [
                    'approval_id' => $approval->id,
                    'sale_id' => $sale->id,
                ]
            );

            return $approval->refresh();
        });
    }
}
