<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class StockMovement extends Model
{
    use HasFactory;

    protected $fillable = [
        'business_id',
        'product_id',
        'type',
        'qty_change',
        'unit_cost',
        'stock_after',
        'ref_type',
        'ref_id',
        'reason',
        'user_id',
    ];

    protected function casts(): array
    {
        return [
            'qty_change'  => 'integer',
            'unit_cost'   => 'integer',
            'stock_after' => 'integer',
            'ref_id'      => 'integer',
        ];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
