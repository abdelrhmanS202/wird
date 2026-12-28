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
        'azan_enabled_prayers',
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
        'general_dhikr_friday_enabled',
        'general_dhikr_friday_thursday_night',
        'general_dhikr_friday_interval_minutes',
        'general_dhikr_friday_sound_id',
        'wird_custom_sound_name',
        'wird_custom_sound_url',
        'mushaf_bookmark_page',
        'mushaf_bookmarks',
        'sunnah_monday_thursday_enabled',
        'sunnah_white_days_enabled',
        'sunnah_friday_eve_enabled',
        'sunnah_suhoor_enabled',
        'sunnah_suhoor_minutes_before_fajr',
        'sunnah_evening_reminder_time',
        'sunnah_kahf_friday_enabled',
        'sunnah_arafah_ashura_enabled',
        'khatmah_daily_reminder_enabled',
        'wird_overdue_reminder_enabled',
        'hadith_treasures_daily_enabled',
        'hadith_treasures_sunrise_sunset_enabled',
        'hadith_treasures_daily_time',
        'hadith_treasures_selected_ids',
    ];

    protected function casts(): array
    {
        return [
            'azan_enabled' => 'boolean',
            'azan_enabled_prayers' => 'array',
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
            'general_dhikr_friday_enabled' => 'boolean',
            'general_dhikr_friday_thursday_night' => 'boolean',
            'general_dhikr_friday_interval_minutes' => 'integer',
            'mushaf_bookmark_page' => 'integer',
            'mushaf_bookmarks' => 'array',
            'sunnah_monday_thursday_enabled' => 'boolean',
            'sunnah_white_days_enabled' => 'boolean',
            'sunnah_friday_eve_enabled' => 'boolean',
            'sunnah_suhoor_enabled' => 'boolean',
            'sunnah_suhoor_minutes_before_fajr' => 'integer',
            'sunnah_kahf_friday_enabled' => 'boolean',
            'sunnah_arafah_ashura_enabled' => 'boolean',
            'khatmah_daily_reminder_enabled' => 'boolean',
            'wird_overdue_reminder_enabled' => 'boolean',
            'hadith_treasures_daily_enabled' => 'boolean',
            'hadith_treasures_sunrise_sunset_enabled' => 'boolean',
            'hadith_treasures_selected_ids' => 'array',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
