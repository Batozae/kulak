<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReturnRequest\StoreReturnRequest;
use App\Http\Resources\ApprovalResource;
use App\Models\Sale;
use App\Services\ReturnRequestService;
use Illuminate\Http\JsonResponse;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ReturnRequestController extends Controller
{
    public function __construct(private ReturnRequestService $service) {}

    public function store(StoreReturnRequest $request, Sale $sale): JsonResponse
    {
        $approval = $this->service->create($sale, $request->user(), $request->validated());
        $approval->load(['requester', 'subject']);
        return response()->json(['data' => new ApprovalResource($approval)], 201);
    }
}
