<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\NotificationResource;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function __construct(
        private NotificationService $service
    ) {}

    public function index(Request $request): JsonResponse
    {
        $unread = $request->boolean('unread');
        $perPage = min(100, max(1, (int) $request->query('per_page', 15)));

        $paginator = $this->service->listForUser($request->user(), $unread, $perPage);

        return response()->json([
            'data' => NotificationResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
            ],
        ]);
    }

    public function unreadCount(Request $request): JsonResponse
    {
        $count = $this->service->getUnreadCount($request->user());

        return response()->json([
            'data' => [
                'count' => $count,
            ],
        ]);
    }

    public function markAsRead(Request $request, int $id): JsonResponse
    {
        $notification = $this->service->markAsRead($id, $request->user());

        return response()->json([
            'data' => new NotificationResource($notification),
        ]);
    }

    public function readAll(Request $request): JsonResponse
    {
        $updated = $this->service->markAllAsRead($request->user());

        return response()->json([
            'data' => [
                'message' => 'Semua notifikasi ditandai sudah dibaca.',
                'count'   => $updated,
            ],
        ]);
    }
}
