<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Wird extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'user_id',
        'title',
        'type',
        'schedule_type',
        'fixed_time',
        'prayer_name',
        'offset_minutes',
        'pre_alarm_minutes',
        'target_units',
        'unit_label',
        'frequency',
        'selected_days',
        'duration_plan',
        'media_link',
        'current_page',
        'pending_physical_pledge',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
        'pending_physical_pledge' => 'boolean',
        'offset_minutes' => 'integer',
        'pre_alarm_minutes' => 'integer',
        'target_units' => 'integer',
        'current_page' => 'integer',
        'selected_days' => 'array',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function logs()
    {
        return $this->hasMany(WirdLog::class);
    }
}
