<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PredictionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $product = $this->product;

        return [
            'product' => $product ? [
                'id' => $product->id,
                'name' => $product->name,
                'stock_qty' => $product->stock_qty,
                'unit' => $product->unit,
            ] : null,
            'supplier' => $product?->supplier ? [
                'id' => $product->supplier->id,
                'name' => $product->supplier->name,
            ] : null,
            'computed_on' => $this->computed_on?->toDateString(),
            'model' => $this->model,
            'daily_rate' => (float) $this->daily_rate,
            'days_left' => $this->days_left,
            'safety_stock' => $this->safety_stock,
            'reorder_point' => $this->reorder_point,
            'suggested_qty' => $this->suggested_qty,
            'est_cost' => $this->est_cost,
            'confidence' => $this->confidence,
            'fallback_used' => $this->fallback_used,
            'abc' => $this->abc ?? 'C',
            'needs_restock' => $product !== null && (int) $product->stock_qty <= (int) $this->reorder_point,
        ];
    }
}
