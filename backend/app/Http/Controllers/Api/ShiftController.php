<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Shift\CloseShiftRequest;
use App\Http\Requests\Shift\ForceCloseShiftRequest;
use App\Http\Requests\Shift\OpenShiftRequest;
use App\Http\Requests\Shift\StoreCashMovementRequest;
use App\Http\Resources\CashMovementResource;
use App\Http\Resources\ShiftResource;
use App\Services\CashLedgerService;
use App\Services\ShiftService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ShiftController extends Controller
{
    public function __construct(
        private ShiftService $shiftService,
        private CashLedgerService $cashLedger
    ) {}

    public function open(OpenShiftRequest $request): JsonResponse
    {
        $shift = $this->shiftService->open($request->user(), $request->validated());

        return response()->json([
            'data' => new ShiftResource($shift),
        ], 201);
    }

    public function current(Request $request): JsonResponse
    {
        $shift = $this->shiftService->getCurrent($request->user());

        if (!$shift) {
            return response()->json([
                'data' => null,
            ]);
        }

        $summary = $this->cashLedger->summary($shift);
        $resource = (new ShiftResource($shift))->additional(['summary' => $summary]);

        return response()->json([
            'data' => $resource,
        ]);
    }

    public function closeCurrent(CloseShiftRequest $request): JsonResponse
    {
        $shift = $this->shiftService->closeCurrent($request->user(), $request->validated());

        return response()->json([
            'data' => new ShiftResource($shift),
        ]);
    }

    public function forceClose(ForceCloseShiftRequest $request, int $id): JsonResponse
    {
        $shift = $this->shiftService->forceClose($request->user(), $id, $request->validated());

        return response()->json([
            'data' => new ShiftResource($shift),
        ]);
    }

    public function storeMovement(StoreCashMovementRequest $request): JsonResponse
    {
        $movement = $this->shiftService->recordMovement($request->user(), $request->validated());

        return response()->json([
            'data' => new CashMovementResource($movement),
        ], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $paginator = $this->shiftService->list($request->user(), $request->query());

        return response()->json([
            'data' => ShiftResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $shift = $this->shiftService->find($request->user(), $id);

        return response()->json([
            'data' => new ShiftResource($shift),
        ]);
    }

    public function cashMovements(Request $request, int $id): JsonResponse
    {
        $movements = $this->shiftService->getMovements($request->user(), $id);

        return response()->json([
            'data' => CashMovementResource::collection($movements),
            'meta' => [
                'total' => $movements->count(),
            ],
        ]);
    }
}
