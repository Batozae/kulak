<?php

namespace App\Repositories;

use App\Models\Notification;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class NotificationRepository
{
    public function existsForBusinessTypeOnDate(int $businessId, string $type, Carbon $date): bool
    {
        $start = $date->copy()->timezone('Asia/Jakarta')->startOfDay()->utc();
        $end = $date->copy()->timezone('Asia/Jakarta')->endOfDay()->utc();

        return Notification::where('business_id', $businessId)->where('type', $type)
            ->whereBetween('created_at', [$start, $end])->exists();
    }

    public function paginateForUser(User $user, bool $unreadOnly = false, int $perPage = 15): LengthAwarePaginator
    {
        $query = Notification::where('business_id', $user->business_id)
            ->where('user_id', $user->id);

        if ($unreadOnly) {
            $query->whereNull('read_at');
        }

        return $query->orderByDesc('id')->paginate($perPage);
    }

    public function countUnreadForUser(User $user): int
    {
        return Notification::where('business_id', $user->business_id)
            ->where('user_id', $user->id)
            ->whereNull('read_at')
            ->count();
    }

    public function findForUser(int $id, User $user): ?Notification
    {
        return Notification::where('business_id', $user->business_id)
            ->where('user_id', $user->id)
            ->whereKey($id)
            ->first();
    }

    public function markAsRead(Notification $notification): Notification
    {
        if ($notification->read_at === null) {
            $notification->update(['read_at' => now()]);
            $notification->refresh();
        }

        return $notification;
    }

    public function markAllAsReadForUser(User $user): int
    {
        return Notification::where('business_id', $user->business_id)
            ->where('user_id', $user->id)
            ->whereNull('read_at')
            ->update(['read_at' => now()]);
    }
}
