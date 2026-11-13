<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\Notification;
use App\Models\User;
use App\Repositories\NotificationRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class NotificationService
{
    public function __construct(
        private NotificationRepository $repository
    ) {}

    /**
     * Kirim notifikasi ke satu atau banyak penerima.
     * Satu baris per penerima, business_id diambil dari penerima.
     */
    public function notify(User|Collection $recipients, string $type, string $title, string $body, array $data = []): void
    {
        $items = $recipients instanceof User ? collect([$recipients]) : $recipients;

        foreach ($items as $recipient) {
            Notification::create([
                'business_id' => $recipient->business_id,
                'user_id'     => $recipient->id,
                'type'        => $type,
                'title'       => $title,
                'body'        => $body,
                'data'        => empty($data) ? null : $data,
            ]);
        }
    }

    /**
     * Kirim notifikasi ke semua user dengan peran owner yang aktif pada bisnis tertentu.
     */
    public function notifyOwners(int $businessId, string $type, string $title, string $body, array $data = []): void
    {
        $owners = User::where('business_id', $businessId)
            ->where('role', UserRole::Owner)
            ->where('is_active', true)
            ->get();

        if ($owners->isNotEmpty()) {
            $this->notify($owners, $type, $title, $body, $data);
        }
    }

    public function notifyOwnersOncePerDay(
        int $businessId,
        string $type,
        string $title,
        string $body,
        Carbon $date,
        array $data = [],
    ): bool {
        if ($this->repository->existsForBusinessTypeOnDate($businessId, $type, $date)) {
            return false;
        }
        $this->notifyOwners($businessId, $type, $title, $body, $data);
        return true;
    }

    public function listForUser(User $user, bool $unreadOnly = false, int $perPage = 15): LengthAwarePaginator
    {
        return $this->repository->paginateForUser($user, $unreadOnly, $perPage);
    }

    public function getUnreadCount(User $user): int
    {
        return $this->repository->countUnreadForUser($user);
    }

    public function markAsRead(int $id, User $user): Notification
    {
        $notification = $this->repository->findForUser($id, $user);

        if (!$notification) {
            throw new NotFoundHttpException('Notifikasi tidak ditemukan.');
        }

        return $this->repository->markAsRead($notification);
    }

    public function markAllAsRead(User $user): int
    {
        return $this->repository->markAllAsReadForUser($user);
    }
}
