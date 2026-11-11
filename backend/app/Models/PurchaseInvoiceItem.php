<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PurchaseInvoiceItem extends Model
{
    protected $fillable = ['business_id', 'invoice_id', 'product_id', 'qty', 'unit_cost'];

    protected function casts(): array
    {
        return ['qty' => 'integer', 'unit_cost' => 'integer'];
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}
