<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ProtectionSetting extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'is_web_protection_enabled',
        'is_app_protection_enabled',
        'is_keyword_filtering_enabled',
        'block_social_during_prayer',
        'prayer_block_duration_minutes',
        'block_social_during_wird',
        'social_reminder_interval_minutes',
        'preferred_dns_provider',
        'block_duration_minutes',
        'temptation_apps',
        'custom_websites',
        'custom_keywords',
    ];

    protected function casts(): array
    {
        return [
            'is_web_protection_enabled' => 'boolean',
            'is_app_protection_enabled' => 'boolean',
            'is_keyword_filtering_enabled' => 'boolean',
            'block_social_during_prayer' => 'boolean',
            'prayer_block_duration_minutes' => 'integer',
            'block_social_during_wird' => 'boolean',
            'social_reminder_interval_minutes' => 'integer',
            'block_duration_minutes' => 'integer',
            'temptation_apps' => 'array',
            'custom_websites' => 'array',
            'custom_keywords' => 'array',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
