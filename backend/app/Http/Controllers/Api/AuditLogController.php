<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AuditLog\AuditLogFilterRequest;
use App\Http\Resources\AuditLogResource;
use App\Models\User;
use App\Repositories\AuditLogRepository;
use Illuminate\Http\JsonResponse;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class AuditLogController extends Controller
{
    public function __construct(private AuditLogRepository $auditLogs) {}

    public function index(AuditLogFilterRequest $request): JsonResponse
    {
        $businessId = (int) $request->user()->business_id;
        $filters = $request->validated();

        if (!empty($filters['user_id'])) {
            $userExists = User::where('business_id', $businessId)
                ->whereKey($filters['user_id'])
                ->exists();

            if (!$userExists) {
                throw new NotFoundHttpException('User tidak ditemukan.');
            }
        }

        $range = $request->dateRange();
        $paginator = $this->auditLogs->paginate(
            $businessId,
            $filters,
            $range['start_utc'],
            $range['end_utc'],
            20
        );

        return response()->json([
            'data' => AuditLogResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
                'from'         => $range['from_string'],
                'to'           => $range['to_string'],
            ],
        ]);
    }
}
