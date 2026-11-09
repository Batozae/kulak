<?php

namespace App\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;

class InsufficientStockException extends Exception
{
    public function __construct(
        public readonly int $productId,
        public readonly int $available,
        string $productName,
    ) {
        parent::__construct("Stok produk {$productName} tidak mencukupi.");
    }

    public function render($request): JsonResponse
    {
        return response()->json([
            'message'    => $this->getMessage(),
            'code'       => 'insufficient_stock',
            'product_id' => $this->productId,
            'available'  => $this->available,
        ], 409);
    }
}
