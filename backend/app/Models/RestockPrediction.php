<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RestockPrediction extends Model
{
    protected $fillable = ['business_id', 'product_id', 'computed_on', 'model', 'daily_rate', 'days_left', 'safety_stock', 'reorder_point', 'suggested_qty', 'est_cost', 'confidence', 'fallback_used'];

    protected function casts(): array
    {
        return ['computed_on' => 'date', 'daily_rate' => 'decimal:4', 'days_left' => 'integer', 'safety_stock' => 'integer', 'reorder_point' => 'integer', 'suggested_qty' => 'integer', 'est_cost' => 'integer', 'confidence' => 'string', 'fallback_used' => 'boolean'];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}
