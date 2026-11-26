<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class HifzPlan extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'user_id',
        'title',
        'surah_number',
        'surah_name',
        'start_ayah',
        'end_ayah',
        'target_repeats',
        'completed_repeats',
        'selected_sheikh_id',
        'echo_pause_enabled',
        'echo_pause_seconds',
        'status',
        'mastery_score',
        'is_active',
        'last_practiced_at',
        'next_review_at',
    ];

    protected $casts = [
        'surah_number' => 'integer',
        'start_ayah' => 'integer',
        'end_ayah' => 'integer',
        'target_repeats' => 'integer',
        'completed_repeats' => 'integer',
        'echo_pause_enabled' => 'boolean',
        'echo_pause_seconds' => 'integer',
        'mastery_score' => 'integer',
        'is_active' => 'boolean',
        'last_practiced_at' => 'datetime',
        'next_review_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function sessions(): HasMany
    {
        return $this->hasMany(HifzSession::class);
    }

    public function getProgressPercentageAttribute(): float
    {
        if ($this->target_repeats <= 0) {
            return 1.0;
        }
        return min(1.0, round($this->completed_repeats / $this->target_repeats, 3));
    }
}
