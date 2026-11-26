<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Khatmah extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'user_id',
        'title',
        'target_days',
        'start_page',
        'current_page',
        'daily_target_pages',
        'start_date',
        'expected_end_date',
        'is_completed',
        'is_active',
        'bonus_pages',
    ];

    protected $casts = [
        'start_date' => 'date',
        'expected_end_date' => 'date',
        'is_completed' => 'boolean',
        'is_active' => 'boolean',
        'target_days' => 'integer',
        'start_page' => 'integer',
        'current_page' => 'integer',
        'daily_target_pages' => 'integer',
        'bonus_pages' => 'integer',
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
