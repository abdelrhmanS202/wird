<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class DailyTasbihLog extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'log_date',
        'count',
        'target_count',
        'source',
        'milestone_500_reached',
    ];

    protected function casts(): array
    {
        return [
            'log_date' => 'date:Y-m-d',
            'count' => 'integer',
            'target_count' => 'integer',
            'milestone_500_reached' => 'boolean',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
