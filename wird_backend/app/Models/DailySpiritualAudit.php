<?php

namespace App\Models;

use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DailySpiritualAudit extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'audit_date',
        'prayers_completed',
        'wird_completed',
        'dhikr_completed',
        'sabah_adhkar_completed',
        'masaa_adhkar_completed',
        'gaze_completed',
        'witr_completed',
        'wird_completion_source',
        'notes',
    ];

    protected $casts = [
        'prayers_completed' => 'boolean',
        'wird_completed' => 'boolean',
        'dhikr_completed' => 'boolean',
        'sabah_adhkar_completed' => 'boolean',
        'masaa_adhkar_completed' => 'boolean',
        'gaze_completed' => 'boolean',
        'witr_completed' => 'boolean',
    ];

    public function getAuditDateAttribute($value): ?Carbon
    {
        return $value ? Carbon::parse($value) : null;
    }

    public function setAuditDateAttribute($value): void
    {
        $this->attributes['audit_date'] = $value ? Carbon::parse($value)->toDateString() : null;
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
