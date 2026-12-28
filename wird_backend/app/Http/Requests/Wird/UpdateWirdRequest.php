<?php

namespace App\Http\Requests\Wird;

use Illuminate\Foundation\Http\FormRequest;

class UpdateWirdRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => 'sometimes|required|string|max:255',
            'type' => 'sometimes|required|string|in:quran,reading,youtube,custom,hadith,sleep,adhkar,hifz',
            'schedule_type' => 'nullable|string|in:fixed_time,prayer_linked',
            'fixed_time' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'prayer_name' => 'nullable|string|max:50',
            'offset_minutes' => 'nullable|integer|min:-720|max:720',
            'pre_alarm_minutes' => 'nullable|integer|min:0|max:120',
            'sleep_guard_mode' => 'nullable|string|in:auto_block,notify_then_block',
            'sleep_snooze_minutes' => 'nullable|integer|min:5|max:30',
            'block_social_media' => 'nullable|boolean',
            'block_before_minutes' => 'nullable|integer|min:0|max:120',
            'alert_sound_raw' => 'nullable|string|max:80',
            'alert_ring_mode' => 'nullable|string|in:ring_loud,app_sound,silent',
            'ring_on_silent' => 'nullable|boolean',
            'boost_volume' => 'nullable|boolean',
            'custom_sound_name' => 'nullable|string|max:150',
            'target_units' => 'nullable|integer|min:1|max:10000',
            'unit_label' => 'nullable|string|max:50',
            'frequency' => 'nullable|string|in:daily,weekly,custom_days,every_other_day',
            'selected_days' => 'nullable|array|max:7',
            'selected_days.*' => 'integer|between:0,6',
            'duration_plan' => 'nullable|string|max:50',
            'media_link' => 'nullable|string|url:http,https|max:500',
            'current_page' => 'nullable|integer|min:1|max:10000',
            'is_active' => 'nullable|boolean',
            'prayer_times' => 'nullable|array',
            'prayer_times.fajr' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'prayer_times.dhuhr' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'prayer_times.asr' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'prayer_times.maghrib' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'prayer_times.isha' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
        ];
    }
}
