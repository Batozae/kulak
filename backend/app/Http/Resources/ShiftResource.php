<?php

namespace App\Http\Resources;

use App\Enums\UserRole;
use App\Services\CashLedgerService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ShiftResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        $isOwner = $user && $user->role === UserRole::Owner;
        $isClosed = in_array($this->status, ['closed', 'force_closed']);

        $data = [
            'id'           => $this->id,
            'business_id'  => $this->business_id,
            'user_id'      => $this->user_id,
            'opened_at'    => $this->opened_at?->toISOString(),
            'closed_at'    => $this->closed_at?->toISOString(),
            'opening_cash' => $this->opening_cash,
            'status'       => $this->status,
            'closed_by'    => $this->closed_by,
            'close_note'   => $this->close_note,
            'created_at'   => $this->created_at?->toISOString(),
            'updated_at'   => $this->updated_at?->toISOString(),
        ];

        // Blind Close rule:
        // - Kasir saat open: expected_cash dan difference TIDAK disertakan
        // - Owner: selalu mendapat expected_cash
        // - Shift yang sudah ditutup (closed / force_closed): semua mendapat expected_cash, counted_cash, difference
        if ($isClosed) {
            $data['expected_cash'] = $this->expected_cash;
            $data['counted_cash']  = $this->counted_cash;
            $data['difference']    = $this->difference;
        } elseif ($isOwner) {
            // Owner saat shift open: sertakan expected_cash (ambil nilai tersimpan atau hitung secara realtime)
            $expected = $this->expected_cash;
            if ($expected === null) {
                $ledger = app(CashLedgerService::class);
                $expected = $ledger->expected($this->resource);
            }
            $data['expected_cash'] = $expected;
            $data['counted_cash']  = $this->counted_cash;
            $data['difference']    = $this->difference;
        }

        // Jika summary disertakan (misalnya pada GET /shifts/current)
        if (isset($this->additional['summary'])) {
            $data['summary'] = $this->additional['summary'];
        }

        return $data;
    }
}
