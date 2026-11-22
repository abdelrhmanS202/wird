<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class WirdLog extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'wird_id',
        'khatmah_id',
        'log_date',
        'from_page',
        'to_page',
        'actual_units',
        'bonus_units',
        'reading_mode',
        'notes',
    ];

    protected $casts = [
        'log_date' => 'date',
        'from_page' => 'integer',
        'to_page' => 'integer',
        'actual_units' => 'integer',
        'bonus_units' => 'integer',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function wird()
    {
        return $this->belongsTo(Wird::class);
    }

    public function khatmah()
    {
        return $this->belongsTo(Khatmah::class);
    }
}
