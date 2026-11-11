<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class StockOpnameItem extends Model
{
    protected $fillable = ['business_id', 'opname_id', 'product_id', 'system_qty', 'counted_qty', 'diff', 'reason'];

    protected function casts(): array
    {
        return ['system_qty' => 'integer', 'counted_qty' => 'integer', 'diff' => 'integer'];
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}
