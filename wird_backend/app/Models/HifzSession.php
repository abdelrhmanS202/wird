<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HifzSession extends Model
{
    use HasFactory;

    protected $fillable = [
        'hifz_plan_id',
        'user_id',
        'session_type',
        'repetitions_completed',
        'duration_seconds',
        'test_score',
    ];

    protected $casts = [
        'hifz_plan_id' => 'integer',
        'user_id' => 'integer',
        'repetitions_completed' => 'integer',
        'duration_seconds' => 'integer',
        'test_score' => 'integer',
    ];

    public function plan(): BelongsTo
    {
        return $this->belongsTo(HifzPlan::class, 'hifz_plan_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
