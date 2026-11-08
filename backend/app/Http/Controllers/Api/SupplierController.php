<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Catalog\StoreSupplierRequest;
use App\Http\Requests\Catalog\UpdateSupplierRequest;
use App\Http\Resources\SupplierResource;
use App\Services\SupplierService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SupplierController extends Controller
{
    public function __construct(private SupplierService $supplierService) {}

    public function index(Request $request): JsonResponse
    {
        $suppliers = $this->supplierService->list($request->user());

        return response()->json([
            'data' => SupplierResource::collection($suppliers),
            'meta' => ['total' => $suppliers->count()],
        ]);
    }

    public function store(StoreSupplierRequest $request): JsonResponse
    {
        $supplier = $this->supplierService->create($request->user(), $request->validated());

        return response()->json([
            'data' => new SupplierResource($supplier),
        ], 201);
    }

    public function update(UpdateSupplierRequest $request, int $id): JsonResponse
    {
        $supplier = $this->supplierService->update($request->user(), $id, $request->validated());

        return response()->json([
            'data' => new SupplierResource($supplier),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->supplierService->delete($request->user(), $id);

        return response()->json([
            'data' => ['message' => 'Supplier berhasil dihapus.'],
        ]);
    }
}
