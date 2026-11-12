<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Approval\ApprovalDecisionRequest;
use App\Http\Requests\Approval\RejectApprovalRequest;
use App\Http\Resources\ApprovalResource;
use App\Models\ApprovalRequest;
use App\Repositories\ApprovalRequestRepository;
use App\Services\ApprovalService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ApprovalController extends Controller
{
    public function __construct(
        private ApprovalRequestRepository $repository,
        private ApprovalService $service
    ) {}

    public function index(Request $request): JsonResponse
    {
        $paginator = $this->repository->paginateForBusiness(
            $request->user()->business_id,
            $request->query('status'),
            min(100, max(1, (int) $request->query('per_page', 15)))
        );
        return response()->json([
            'data' => ApprovalResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
                'last_page' => $paginator->lastPage(),
            ],
        ]);
    }

    public function approve(ApprovalDecisionRequest $request, ApprovalRequest $approval): JsonResponse
    {
        $approval = $this->service->approve($approval, $request->user(), $request->validated()['note'] ?? null);
        $approval->load(['requester', 'decider', 'subject']);
        return response()->json(['data' => new ApprovalResource($approval)]);
    }

    public function reject(RejectApprovalRequest $request, ApprovalRequest $approval): JsonResponse
    {
        $approval = $this->service->reject($approval, $request->user(), $request->validated()['note']);
        $approval->load(['requester', 'decider', 'subject']);
        return response()->json(['data' => new ApprovalResource($approval)]);
    }
}
