<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ForecastBacktest extends Model
{
    protected $fillable = ['business_id', 'product_id', 'computed_on', 'model', 'window_start', 'window_end', 'mae', 'wape', 'selected'];

    protected function casts(): array
    {
        return ['computed_on' => 'date', 'window_start' => 'date', 'window_end' => 'date', 'mae' => 'decimal:4', 'wape' => 'decimal:4', 'selected' => 'boolean'];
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
