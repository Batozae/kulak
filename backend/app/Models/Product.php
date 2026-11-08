<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Product extends Model
{
    use HasFactory;

    protected $fillable = [
        'business_id',
        'category_id',
        'supplier_id',
        'barcode',
        'name',
        'sell_price',
        'avg_cost',
        'unit',
        'min_stock',
        'target_cover_days',
        'image_path',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'sell_price'        => 'integer',
            'avg_cost'          => 'integer',
            'stock_qty'         => 'integer',
            'min_stock'         => 'integer',
            'target_cover_days' => 'integer',
            'first_stocked_at'  => 'datetime',
            'is_active'         => 'boolean',
        ];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function supplier(): BelongsTo
    {
        return $this->belongsTo(Supplier::class);
    }

    public function promos(): HasMany
    {
        return $this->hasMany(Promo::class);
    }
}
