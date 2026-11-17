<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\Attendance;
use App\Models\User;
use App\Repositories\AttendanceRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class AttendanceService
{
    public function __construct(private AttendanceRepository $attendances) {}

    public function clockIn(User $user, ?string $note = null): Attendance
    {
        return DB::transaction(function () use ($user, $note) {
            $existing = $this->attendances->findOpenForUser($user->id, $user->business_id, true);
            if ($existing) {
                throw new ConflictHttpException('Kasir sudah memiliki absensi yang sedang aktif.');
            }

            try {
                $att = $this->attendances->create([
                    'business_id' => $user->business_id,
                    'user_id'     => $user->id,
                    'clock_in'    => Carbon::now('Asia/Jakarta'),
                    'note'        => $note,
                    'open_lock'   => 1,
                ]);

                return $att->refresh();
            } catch (QueryException $e) {
                if (str_contains($e->getMessage(), 'attendances_user_id_open_lock_unique') || $e->getCode() == 23000) {
                    throw new ConflictHttpException('Kasir sudah memiliki absensi yang sedang aktif.');
                }
                throw $e;
            }
        });
    }

    public function clockOut(User $user): Attendance
    {
        return DB::transaction(function () use ($user) {
            $att = $this->attendances->findOpenForUser($user->id, $user->business_id, true);
            if (!$att) {
                throw new ConflictHttpException('Tidak ada absensi aktif yang dapat ditutup.');
            }

            $att->update([
                'clock_out' => Carbon::now('Asia/Jakarta'),
                'open_lock' => null,
            ]);

            return $att->refresh();
        });
    }

    public function list(
        User $user,
        ?int $filterUserId,
        Carbon $startUtc,
        Carbon $endUtc,
        int $perPage = 15
    ): LengthAwarePaginator {
        if ($user->role === UserRole::Cashier) {
            $userId = $user->id;
        } else {
            if ($filterUserId !== null) {
                $exists = User::where('business_id', $user->business_id)
                    ->whereKey($filterUserId)
                    ->exists();

                if (!$exists) {
                    throw new NotFoundHttpException('User tidak ditemukan.');
                }
            }
            $userId = $filterUserId;
        }

        return $this->attendances->paginate($user->business_id, $userId, $startUtc, $endUtc, $perPage);
    }

    public function getReport(
        User $user,
        ?int $filterUserId,
        Carbon $startUtc,
        Carbon $endUtc
    ): array {
        if ($filterUserId !== null) {
            $exists = User::where('business_id', $user->business_id)
                ->whereKey($filterUserId)
                ->exists();

            if (!$exists) {
                throw new NotFoundHttpException('User tidak ditemukan.');
            }
        }

        return $this->attendances->getAttendanceReport($user->business_id, $filterUserId, $startUtc, $endUtc);
    }
}
