<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SaleItem extends Model
{
    use HasFactory;

    protected $fillable = [
        'business_id',
        'sale_id',
        'product_id',
        'name_snapshot',
        'qty',
        'price',
        'cost_snapshot',
        'discount',
        'promo_id',
    ];

    protected function casts(): array
    {
        return [
            'qty'           => 'integer',
            'price'         => 'integer',
            'cost_snapshot' => 'integer',
            'discount'      => 'integer',
        ];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function sale(): BelongsTo
    {
        return $this->belongsTo(Sale::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    public function promo(): BelongsTo
    {
        return $this->belongsTo(Promo::class);
    }
}
