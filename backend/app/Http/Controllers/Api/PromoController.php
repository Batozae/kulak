<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Catalog\StorePromoRequest;
use App\Http\Requests\Catalog\UpdatePromoRequest;
use App\Http\Resources\PromoResource;
use App\Services\PromoService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PromoController extends Controller
{
    public function __construct(private PromoService $promoService) {}

    public function index(Request $request): JsonResponse
    {
        $promos = $this->promoService->list($request->user());

        return response()->json([
            'data' => PromoResource::collection($promos),
            'meta' => ['total' => $promos->count()],
        ]);
    }

    public function store(StorePromoRequest $request): JsonResponse
    {
        $promo = $this->promoService->create($request->user(), $request->validated());

        return response()->json([
            'data' => new PromoResource($promo),
        ], 201);
    }

    public function update(UpdatePromoRequest $request, int $id): JsonResponse
    {
        $promo = $this->promoService->update($request->user(), $id, $request->validated());

        return response()->json([
            'data' => new PromoResource($promo),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $promo = $this->promoService->delete($request->user(), $id);

        return response()->json([
            'data' => new PromoResource($promo),
        ]);
    }
}
