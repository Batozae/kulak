<?php

namespace App\Models;

use App\Enums\ApprovalStatus;
use App\Enums\ReturnType;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\Relations\MorphTo;

class ApprovalRequest extends Model
{
    protected $fillable = [
        'business_id', 'type', 'requested_by', 'status', 'subject_type', 'subject_id',
        'payload', 'decided_by', 'decided_at', 'note',
    ];

    protected function casts(): array
    {
        return [
            'type' => ReturnType::class,
            'status' => ApprovalStatus::class,
            'payload' => 'array',
            'decided_at' => 'datetime',
        ];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function requester(): BelongsTo
    {
        return $this->belongsTo(User::class, 'requested_by');
    }

    public function decider(): BelongsTo
    {
        return $this->belongsTo(User::class, 'decided_by');
    }

    public function subject(): MorphTo
    {
        return $this->morphTo();
    }

    public function saleReturn(): HasOne
    {
        return $this->hasOne(SaleReturn::class);
    }
}
