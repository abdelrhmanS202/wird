<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PrayerSettingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'azan_voice' => $this->azan_voice ?? 'makkah',
            'pre_prayer_sound' => $this->pre_prayer_sound ?? 'takbeer_gentle',
            'custom_azan_name' => $this->custom_azan_name,
            'custom_azan_url' => $this->custom_azan_url,
            'custom_pre_sound_name' => $this->custom_pre_sound_name,
            'custom_pre_sound_url' => $this->custom_pre_sound_url,
            'azan_enabled' => (bool) ($this->azan_enabled ?? true),
            'pre_alert_enabled' => (bool) ($this->pre_alert_enabled ?? true),
            'pre_alert_minutes' => (int) ($this->pre_alert_minutes ?? 15),
            'ring_on_silent' => (bool) ($this->ring_on_silent ?? true),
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
            'general_dhikr_quiet_start' => $this->general_dhikr_quiet_start ?? '23:00',
            'general_dhikr_quiet_end' => $this->general_dhikr_quiet_end ?? '05:00',
            'general_dhikr_sound_id' => $this->general_dhikr_sound_id ?? 'soft_chime',
            'general_dhikr_custom_sound_name' => $this->general_dhikr_custom_sound_name,
            'general_dhikr_custom_sound_url' => $this->general_dhikr_custom_sound_url,
            'wird_custom_sound_name' => $this->wird_custom_sound_name,
            'wird_custom_sound_url' => $this->wird_custom_sound_url,
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
