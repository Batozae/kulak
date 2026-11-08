<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Catalog\StoreProductRequest;
use App\Http\Requests\Catalog\UpdateProductRequest;
use App\Http\Requests\Catalog\UploadProductImageRequest;
use App\Http\Resources\ProductResource;
use App\Services\ProductService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    public function __construct(private ProductService $productService) {}

    public function index(Request $request): JsonResponse
    {
        $paginator = $this->productService->list($request->user(), $request->query());

        return response()->json([
            'data' => ProductResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
            ],
        ]);
    }

    public function store(StoreProductRequest $request): JsonResponse
    {
        $product = $this->productService->create($request->user(), $request->validated());

        return response()->json([
            'data' => new ProductResource($product),
        ], 201);
    }

    public function update(UpdateProductRequest $request, int $id): JsonResponse
    {
        $product = $this->productService->update($request->user(), $id, $request->validated());

        return response()->json([
            'data' => new ProductResource($product),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $product = $this->productService->delete($request->user(), $id);

        return response()->json([
            'data' => new ProductResource($product),
        ]);
    }

    public function uploadImage(UploadProductImageRequest $request, int $id): JsonResponse
    {
        $product = $this->productService->uploadImage($request->user(), $id, $request->file('image'));

        return response()->json([
            'data' => new ProductResource($product),
        ], 200);
    }

    public function deleteImage(Request $request, int $id): JsonResponse
    {
        $product = $this->productService->deleteImage($request->user(), $id);

        return response()->json([
            'data' => new ProductResource($product),
        ], 200);
    }
}
