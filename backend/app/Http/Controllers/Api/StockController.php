<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Stock\StoreAdjustmentRequest;
use App\Http\Requests\Stock\StoreOpnameRequest;
use App\Http\Resources\StockMovementResource;
use App\Http\Resources\StockOpnameResource;
use App\Repositories\StockRepository;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class StockController extends Controller
{
    public function __construct(
        private StockService $stockService,
        private StockRepository $repo,
    ) {}

    public function movements(Request $request): JsonResponse
    {
        $p = $this->repo->paginateMovements($request->user()->business_id, $request->query());

        return response()->json([
            'data' => StockMovementResource::collection($p->items()),
            'meta' => $this->meta($p),
        ]);
    }

    public function adjust(StoreAdjustmentRequest $request): JsonResponse
    {
        $movement = $this->stockService->adjust($request->user(), $request->validated());

        return response()->json(['data' => new StockMovementResource($movement)], 201);
    }

    public function opnames(Request $request): JsonResponse
    {
        $p = $this->repo->paginateOpnames($request->user()->business_id);

        return response()->json([
            'data' => StockOpnameResource::collection($p->items()),
            'meta' => $this->meta($p),
        ]);
    }

    public function storeOpname(StoreOpnameRequest $request): JsonResponse
    {
        $opname = $this->stockService->opname($request->user(), $request->validated());

        return response()->json(['data' => new StockOpnameResource($opname)], 201);
    }

    public function showOpname(Request $request, int $id): JsonResponse
    {
        $opname = $this->repo->findOpname($id, $request->user()->business_id);
        if (!$opname) {
            throw new NotFoundHttpException('Opname tidak ditemukan.');
        }

        return response()->json(['data' => new StockOpnameResource($opname)]);
    }

    public function summary(Request $request): JsonResponse
    {
        return response()->json(['data' => $this->repo->inventorySummary($request->user()->business_id)]);
    }

    private function meta($p): array
    {
        return [
            'current_page' => $p->currentPage(),
            'per_page'     => $p->perPage(),
            'total'        => $p->total(),
            'last_page'    => $p->lastPage(),
        ];
    }
}
