<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ProductDailySale extends Model
{
    protected $fillable = ['business_id', 'product_id', 'date', 'qty_sold', 'revenue', 'stockout_flag', 'is_simulated'];

    protected function casts(): array
    {
        return ['date' => 'date', 'qty_sold' => 'integer', 'revenue' => 'integer', 'stockout_flag' => 'boolean', 'is_simulated' => 'boolean'];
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
