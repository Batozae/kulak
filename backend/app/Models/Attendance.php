<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Attendance extends Model
{
    use HasFactory;

    protected $fillable = [
        'business_id',
        'user_id',
        'clock_in',
        'clock_out',
        'note',
        'open_lock',
    ];

    protected function casts(): array
    {
        return [
            'clock_in'   => 'datetime',
            'clock_out'  => 'datetime',
            'open_lock'  => 'integer',
        ];
    }

    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function getDurationMinutesAttribute(): ?int
    {
        if ($this->clock_out === null || $this->clock_in === null) {
            return null;
        }

        return (int) $this->clock_in->diffInMinutes($this->clock_out);
    }
}
