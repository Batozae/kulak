<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CashierPaySetting extends Model
{
    protected $fillable = [
        'business_id',
        'user_id',
        'hourly_rate',
        'commission_pct',
        'effective_from',
    ];

    protected function casts(): array
    {
        return [
            'hourly_rate'    => 'integer',
            'commission_pct' => 'float',
            'effective_from' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }
}
