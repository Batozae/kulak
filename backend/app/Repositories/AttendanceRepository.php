<?php

namespace App\Repositories;

use App\Enums\UserRole;
use App\Models\Attendance;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class AttendanceRepository
{
    public function findOpenForUser(int $userId, int $businessId, bool $lockForUpdate = false): ?Attendance
    {
        $query = Attendance::where('business_id', $businessId)
            ->where('user_id', $userId)
            ->whereNull('clock_out')
            ->where('open_lock', 1);

        if ($lockForUpdate) {
            $query->lockForUpdate();
        }

        return $query->first();
    }

    public function create(array $data): Attendance
    {
        return Attendance::create($data);
    }

    public function paginate(
        int $businessId,
        ?int $userId,
        Carbon $startUtc,
        Carbon $endUtc,
        int $perPage = 15
    ): LengthAwarePaginator {
        $query = Attendance::where('business_id', $businessId)
            ->whereBetween('clock_in', [$startUtc, $endUtc])
            ->with('user');

        if ($userId !== null) {
            $query->where('user_id', $userId);
        }

        return $query->orderByDesc('clock_in')->orderByDesc('id')->paginate($perPage);
    }

    public function getAttendanceReport(
        int $businessId,
        ?int $userId,
        Carbon $startUtc,
        Carbon $endUtc
    ): array {
        $attendances = Attendance::where('business_id', $businessId)
            ->whereBetween('clock_in', [$startUtc, $endUtc])
            ->when($userId !== null, fn ($q) => $q->where('user_id', $userId))
            ->with('user')
            ->get();

        $grouped = $attendances->groupBy('user_id');

        $usersQuery = User::where('business_id', $businessId);
        if ($userId !== null) {
            $usersQuery->where('id', $userId);
        } else {
            $usersQuery->where('role', UserRole::Cashier);
        }
        $cashiers = $usersQuery->orderBy('id')->get()->keyBy('id');

        // Include any user who has attendance in range even if not active cashier
        foreach ($grouped as $uid => $atts) {
            if (!$cashiers->has($uid)) {
                $user = $atts->first()?->user ?? User::find($uid);
                if ($user) {
                    $cashiers->put($uid, $user);
                }
            }
        }

        $report = [];
        foreach ($cashiers as $uid => $user) {
            $userAtts = $grouped->get($uid, collect());

            $daysPresent = $userAtts->map(function (Attendance $att) {
                return $att->clock_in->timezone('Asia/Jakarta')->toDateString();
            })->unique()->count();

            $totalMinutes = 0;
            $openCount = 0;

            foreach ($userAtts as $att) {
                if ($att->clock_out !== null) {
                    $totalMinutes += (int) $att->clock_in->diffInMinutes($att->clock_out);
                } else {
                    $openCount++;
                }
            }

            $report[] = [
                'user' => [
                    'id'   => $user->id,
                    'name' => $user->name,
                ],
                'days_present'  => $daysPresent,
                'total_minutes' => $totalMinutes,
                'open_count'    => $openCount,
            ];
        }

        return $report;
    }
}
