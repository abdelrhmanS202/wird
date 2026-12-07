<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class PrayerSetting extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'azan_voice',
        'pre_prayer_sound',
        'custom_azan_name',
        'custom_azan_url',
        'custom_pre_sound_name',
        'custom_pre_sound_url',
        'azan_enabled',
        'pre_alert_enabled',
        'pre_alert_minutes',
        'ring_on_silent',
        'flip_to_silence',
        'use_fajr_special_azan',
        'fajr_azan_voice',
        'fajr_pre_prayer_sound',
        'city',
        'country',
        'calculation_method',
        'latitude',
        'longitude',
        'use_gps',
        'full_address',
        'general_dhikr_enabled',
        'general_dhikr_interval_minutes',
        'general_dhikr_phrase_mode',
        'general_dhikr_quiet_start',
        'general_dhikr_quiet_end',
        'general_dhikr_sound_id',
        'general_dhikr_custom_sound_name',
        'general_dhikr_custom_sound_url',
        'wird_custom_sound_name',
        'wird_custom_sound_url',
    ];

    protected function casts(): array
    {
        return [
            'azan_enabled' => 'boolean',
            'pre_alert_enabled' => 'boolean',
            'pre_alert_minutes' => 'integer',
            'ring_on_silent' => 'boolean',
            'flip_to_silence' => 'boolean',
            'use_fajr_special_azan' => 'boolean',
            'calculation_method' => 'integer',
            'latitude' => 'float',
            'longitude' => 'float',
            'use_gps' => 'boolean',
            'general_dhikr_enabled' => 'boolean',
            'general_dhikr_interval_minutes' => 'integer',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
