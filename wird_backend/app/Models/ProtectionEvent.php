<?php

namespace App\Models;

use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ProtectionEvent extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'event_date',
        'event_type',
        'target',
        'category',
        'was_blocked',
        'client_event_id',
    ];

    protected $casts = [
        'was_blocked' => 'boolean',
    ];

    public function getEventDateAttribute($value): ?Carbon
    {
        return $value ? Carbon::parse($value) : null;
    }

    public function setEventDateAttribute($value): void
    {
        $this->attributes['event_date'] = $value ? Carbon::parse($value)->toDateString() : null;
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
