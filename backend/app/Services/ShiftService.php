<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\CashMovement;
use App\Models\Shift;
use App\Models\User;
use App\Repositories\CashMovementRepository;
use App\Repositories\ShiftRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ShiftService
{
    public function __construct(
        private ShiftRepository $shifts,
        private CashMovementRepository $cashMovements,
        private CashLedgerService $cashLedger,
        private AuditLogger $auditLogger,
        private NotificationService $notifications
    ) {}

    public function open(User $user, array $data): Shift
    {
        return DB::transaction(function () use ($user, $data) {
            // Cek apakah kasir sudah memiliki shift open
            $existing = Shift::where('user_id', $user->id)
                ->where('status', 'open')
                ->lockForUpdate()
                ->first();

            if ($existing) {
                throw new ConflictHttpException('Kasir sudah memiliki shift yang sedang aktif.');
            }

            try {
                $shift = Shift::create([
                    'business_id'  => $user->business_id,
                    'user_id'      => $user->id,
                    'opened_at'    => now(),
                    'opening_cash' => $data['opening_cash'],
                    'status'       => 'open',
                    'open_lock'    => 1,
                ]);

                return $shift->refresh();
            } catch (QueryException $e) {
                // Tangkap unique violation pada (user_id, open_lock) -> 409
                if (str_contains($e->getMessage(), 'shifts_user_id_open_lock_unique') || $e->getCode() == 23000) {
                    throw new ConflictHttpException('Kasir sudah memiliki shift yang sedang aktif.');
                }
                throw $e;
            }
        });
    }

    public function getCurrent(User $user): ?Shift
    {
        return $this->shifts->findCurrentOpenForUser($user->id, $user->business_id);
    }

    public function closeCurrent(User $user, array $data): Shift
    {
        return DB::transaction(function () use ($user, $data) {
            $shift = Shift::where('user_id', $user->id)
                ->where('status', 'open')
                ->lockForUpdate()
                ->first();

            if (!$shift) {
                throw new ConflictHttpException('Tidak ada shift aktif yang dapat ditutup.');
            }

            $expected = $this->cashLedger->expected($shift);
            $counted = (int) $data['counted_cash'];
            $difference = $counted - $expected;
            $closeNote = isset($data['close_note']) ? trim((string) $data['close_note']) : null;

            if ($difference !== 0 && empty($closeNote)) {
                throw ValidationException::withMessages([
                    'close_note' => ['Catatan penutupan shift wajib diisi jika terdapat selisih kas.'],
                ]);
            }

            $shift->update([
                'expected_cash' => $expected,
                'counted_cash'  => $counted,
                'difference'    => $difference,
                'closed_at'     => now(),
                'closed_by'     => $user->id,
                'close_note'    => $closeNote,
                'status'        => 'closed',
                'open_lock'     => null,
            ]);

            if ($difference !== 0) {
                $this->notifications->notifyOwners(
                    $shift->business_id,
                    'cash.difference',
                    'Selisih Kas Shift',
                    "Terdapat selisih kas pada shift #{$shift->id}.",
                    [
                        'shift_id' => $shift->id,
                    ]
                );
            }

            return $shift->refresh();
        });
    }

    public function forceClose(User $owner, int $id, array $data): Shift
    {
        return DB::transaction(function () use ($owner, $id, $data) {
            $shift = Shift::where('id', $id)
                ->where('business_id', $owner->business_id)
                ->lockForUpdate()
                ->first();

            if (!$shift) {
                throw new NotFoundHttpException('Shift tidak ditemukan.');
            }

            if ($shift->status !== 'open') {
                throw new ConflictHttpException('Shift tidak dapat ditutup paksa karena tidak sedang aktif.');
            }

            $expected = $this->cashLedger->expected($shift);
            $counted = array_key_exists('counted_cash', $data) && $data['counted_cash'] !== null
                ? (int) $data['counted_cash']
                : null;
            $difference = $counted !== null ? ($counted - $expected) : null;
            $closeNote = (string) $data['close_note'];

            $beforeStatus = $shift->status;

            $shift->update([
                'expected_cash' => $expected,
                'counted_cash'  => $counted,
                'difference'    => $difference,
                'closed_at'     => now(),
                'closed_by'     => $owner->id,
                'close_note'    => $closeNote,
                'status'        => 'force_closed',
                'open_lock'     => null,
            ]);

            $refreshed = $shift->refresh();

            $this->auditLogger->log(
                'shift.force_close',
                $refreshed,
                ['status' => $beforeStatus],
                [
                    'status'        => 'force_closed',
                    'expected_cash' => $expected,
                    'counted_cash'  => $counted,
                    'close_note'    => $closeNote,
                ]
            );

            if ($difference !== null && $difference !== 0) {
                $this->notifications->notifyOwners(
                    $shift->business_id,
                    'cash.difference',
                    'Selisih Kas Shift',
                    "Terdapat selisih kas pada shift #{$shift->id}.",
                    [
                        'shift_id' => $shift->id,
                    ]
                );
            }

            return $refreshed;
        });
    }

    public function recordMovement(User $user, array $data): CashMovement
    {
        return DB::transaction(function () use ($user, $data) {
            $shift = Shift::where('user_id', $user->id)
                ->where('status', 'open')
                ->lockForUpdate()
                ->first();

            if (!$shift) {
                throw new ConflictHttpException('Tidak ada shift aktif untuk mencatat mutasi kas.');
            }

            $type = $data['type'];
            $amount = (int) $data['amount'];
            $reason = $data['reason'] ?? null;

            if ($type === 'out') {
                $expected = $this->cashLedger->expected($shift);
                if ($amount > $expected) {
                    throw ValidationException::withMessages([
                        'amount' => ['Jumlah kas keluar melebihi saldo kas yang tersedia.'],
                    ]);
                }
            }

            $movement = $this->cashLedger->record($shift, $type, $amount, $reason);

            return $movement->refresh();
        });
    }

    public function list(User $user, array $filters): LengthAwarePaginator
    {
        $perPage = isset($filters['per_page']) ? (int) $filters['per_page'] : 15;
        if ($perPage < 1) {
            $perPage = 15;
        } elseif ($perPage > 100) {
            $perPage = 100;
        }

        if ($user->role === UserRole::Owner) {
            return $this->shifts->paginateForOwner($user->business_id, $filters, $perPage);
        }

        // Kasir hanya miliknya
        return $this->shifts->paginateForCashier($user->business_id, $user->id, $perPage);
    }

    public function find(User $user, int $id): Shift
    {
        if ($user->role === UserRole::Owner) {
            $shift = $this->shifts->findInBusiness($id, $user->business_id);
        } else {
            $shift = $this->shifts->findForUserInBusiness($id, $user->id, $user->business_id);
        }

        if (!$shift) {
            throw new NotFoundHttpException('Shift tidak ditemukan.');
        }

        return $shift;
    }

    public function getMovements(User $user, int $id): Collection
    {
        $shift = $this->find($user, $id);

        return $this->cashMovements->getForShift($shift->id, $user->business_id);
    }
}
