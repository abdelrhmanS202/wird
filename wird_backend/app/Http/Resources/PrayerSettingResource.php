<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PrayerSettingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
        $rawAzanPrayers = is_array($this->azan_enabled_prayers) ? $this->azan_enabled_prayers : [];
        $azanEnabledPrayers = [];
        foreach ($prayerKeys as $key) {
            $azanEnabledPrayers[$key] = array_key_exists($key, $rawAzanPrayers)
                ? (bool) $rawAzanPrayers[$key]
                : true;
        }

        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'azan_voice' => $this->azan_voice ?? 'naqshbandi',
            'pre_prayer_sound' => $this->pre_prayer_sound ?? 'takbeer_gentle',
            'custom_azan_name' => $this->custom_azan_name,
            'custom_azan_url' => $this->custom_azan_url,
            'custom_pre_sound_name' => $this->custom_pre_sound_name,
            'custom_pre_sound_url' => $this->custom_pre_sound_url,
            'azan_enabled' => (bool) ($this->azan_enabled ?? true),
            'azan_enabled_prayers' => $azanEnabledPrayers,
            'pre_alert_enabled' => (bool) ($this->pre_alert_enabled ?? true),
            'pre_alert_minutes' => (int) ($this->pre_alert_minutes ?? 15),
            'ring_on_silent' => (bool) ($this->ring_on_silent ?? false),
            'flip_to_silence' => (bool) ($this->flip_to_silence ?? true),
            'use_fajr_special_azan' => (bool) ($this->use_fajr_special_azan ?? true),
            'fajr_azan_voice' => $this->fajr_azan_voice,
            'fajr_pre_prayer_sound' => $this->fajr_pre_prayer_sound ?? 'fajr_dedicated',
            'city' => $this->city ?? 'العاشر من رمضان',
            'country' => $this->country ?? 'مصر',
            'calculation_method' => (int) ($this->calculation_method ?? 5),
            'latitude' => $this->latitude !== null ? (float) $this->latitude : null,
            'longitude' => $this->longitude !== null ? (float) $this->longitude : null,
            'use_gps' => (bool) ($this->use_gps ?? false),
            'full_address' => $this->full_address,
            'general_dhikr_enabled' => (bool) ($this->general_dhikr_enabled ?? false),
            'general_dhikr_interval_minutes' => (int) ($this->general_dhikr_interval_minutes ?? 60),
            'general_dhikr_phrase_mode' => $this->general_dhikr_phrase_mode ?? 'auto',
            'general_dhikr_quiet_start' => $this->general_dhikr_quiet_start ?? '22:00',
            'general_dhikr_quiet_end' => $this->general_dhikr_quiet_end ?? '05:00',
            'general_dhikr_sound_id' => $this->general_dhikr_sound_id ?? 'soft_chime',
            'general_dhikr_custom_sound_name' => $this->general_dhikr_custom_sound_name,
            'general_dhikr_custom_sound_url' => $this->general_dhikr_custom_sound_url,
            'general_dhikr_friday_enabled' => (bool) ($this->general_dhikr_friday_enabled ?? true),
            'general_dhikr_friday_thursday_night' => (bool) ($this->general_dhikr_friday_thursday_night ?? true),
            'general_dhikr_friday_interval_minutes' => (int) ($this->general_dhikr_friday_interval_minutes ?? 60),
            'general_dhikr_friday_sound_id' => $this->general_dhikr_friday_sound_id ?? 'yaaimsale',
            'wird_custom_sound_name' => $this->wird_custom_sound_name,
            'wird_custom_sound_url' => $this->wird_custom_sound_url,
            'mushaf_bookmark_page' => $this->mushaf_bookmark_page !== null ? (int) $this->mushaf_bookmark_page : null,
            'mushaf_bookmarks' => is_array($this->mushaf_bookmarks) ? $this->mushaf_bookmarks : [],
            'sunnah_monday_thursday_enabled' => (bool) ($this->sunnah_monday_thursday_enabled ?? true),
            'sunnah_white_days_enabled' => (bool) ($this->sunnah_white_days_enabled ?? true),
            'sunnah_friday_eve_enabled' => (bool) ($this->sunnah_friday_eve_enabled ?? true),
            'sunnah_suhoor_enabled' => (bool) ($this->sunnah_suhoor_enabled ?? true),
            'sunnah_suhoor_minutes_before_fajr' => (int) ($this->sunnah_suhoor_minutes_before_fajr ?? 45),
            'sunnah_evening_reminder_time' => $this->sunnah_evening_reminder_time ?? '21:00',
            'sunnah_kahf_friday_enabled' => (bool) ($this->sunnah_kahf_friday_enabled ?? true),
            'sunnah_arafah_ashura_enabled' => (bool) ($this->sunnah_arafah_ashura_enabled ?? true),
            'khatmah_daily_reminder_enabled' => (bool) ($this->khatmah_daily_reminder_enabled ?? true),
            'wird_overdue_reminder_enabled' => (bool) ($this->wird_overdue_reminder_enabled ?? true),
            'hadith_treasures_daily_enabled' => (bool) ($this->hadith_treasures_daily_enabled ?? true),
            'hadith_treasures_sunrise_sunset_enabled' => (bool) ($this->hadith_treasures_sunrise_sunset_enabled ?? true),
            'hadith_treasures_daily_time' => $this->hadith_treasures_daily_time ?? '15:30',
            'hadith_treasures_selected_ids' => is_array($this->hadith_treasures_selected_ids) ? $this->hadith_treasures_selected_ids : null,
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
