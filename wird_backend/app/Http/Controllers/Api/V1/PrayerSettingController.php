<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\PrayerSettingResource;
use App\Models\PrayerSetting;
use App\Models\UserCustomAudio;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class PrayerSettingController extends Controller
{
    public function getSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $settings = PrayerSetting::firstOrCreate(
            ['user_id' => $user->id],
            [
                'azan_voice' => 'makkah',
                'pre_prayer_sound' => 'takbeer_gentle',
                'azan_enabled' => true,
                'azan_enabled_prayers' => [
                    'fajr' => true,
                    'dhuhr' => true,
                    'asr' => true,
                    'maghrib' => true,
                    'isha' => true,
                ],
                'pre_alert_enabled' => true,
                'pre_alert_minutes' => 15,
                'ring_on_silent' => true,
                'flip_to_silence' => true,
                'use_fajr_special_azan' => true,
                'fajr_azan_voice' => null,
                'fajr_pre_prayer_sound' => 'fajr_dedicated',
                'city' => 'العاشر من رمضان',
                'country' => 'مصر',
                'calculation_method' => 5,
                'use_gps' => false,
                'general_dhikr_enabled' => false,
                'general_dhikr_quiet_start' => '22:00',
                'general_dhikr_quiet_end' => '05:00',
                'general_dhikr_friday_enabled' => true,
                'general_dhikr_friday_thursday_night' => true,
                'general_dhikr_friday_interval_minutes' => 60,
                'general_dhikr_friday_sound_id' => 'yaaimsale',
            ]
        );

        return response()->json([
            'status' => true,
            'message' => 'تم استرجاع إعدادات الأذان والصلاة بنجاح',
            'data' => new PrayerSettingResource($settings),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'azan_voice' => 'nullable|string|max:64',
            'pre_prayer_sound' => 'nullable|string|max:64',
            'custom_azan_name' => 'nullable|string|max:255',
            'custom_azan_url' => 'nullable|string|max:500',
            'custom_pre_sound_name' => 'nullable|string|max:255',
            'custom_pre_sound_url' => 'nullable|string|max:500',
            'azan_enabled' => 'nullable|boolean',
            'azan_enabled_prayers' => 'nullable|array',
            'azan_enabled_prayers.fajr' => 'nullable|boolean',
            'azan_enabled_prayers.dhuhr' => 'nullable|boolean',
            'azan_enabled_prayers.asr' => 'nullable|boolean',
            'azan_enabled_prayers.maghrib' => 'nullable|boolean',
            'azan_enabled_prayers.isha' => 'nullable|boolean',
            'pre_alert_enabled' => 'nullable|boolean',
            'pre_alert_minutes' => 'nullable|integer|min:1|max:60',
            'ring_on_silent' => 'nullable|boolean',
            'flip_to_silence' => 'nullable|boolean',
            'use_fajr_special_azan' => 'nullable|boolean',
            'fajr_azan_voice' => 'nullable|string|max:64',
            'fajr_pre_prayer_sound' => 'nullable|string|max:64',
            'city' => 'nullable|string|max:120',
            'country' => 'nullable|string|max:120',
            'calculation_method' => 'nullable|integer|min:0|max:25',
            'latitude' => 'nullable|numeric|between:-90,90',
            'longitude' => 'nullable|numeric|between:-180,180',
            'use_gps' => 'nullable|boolean',
            'full_address' => 'nullable|string|max:500',
            'general_dhikr_enabled' => 'nullable|boolean',
            'general_dhikr_interval_minutes' => 'nullable|integer|min:5|max:720',
            'general_dhikr_phrase_mode' => 'nullable|string|max:32',
            'general_dhikr_quiet_start' => 'nullable|string|max:8',
            'general_dhikr_quiet_end' => 'nullable|string|max:8',
            'general_dhikr_sound_id' => 'nullable|string|max:64',
            'general_dhikr_custom_sound_name' => 'nullable|string|max:255',
            'general_dhikr_custom_sound_url' => 'nullable|string|max:500',
            'general_dhikr_friday_enabled' => 'nullable|boolean',
            'general_dhikr_friday_thursday_night' => 'nullable|boolean',
            'general_dhikr_friday_interval_minutes' => 'nullable|integer|min:15|max:360',
            'general_dhikr_friday_sound_id' => 'nullable|string|max:64',
            'wird_custom_sound_name' => 'nullable|string|max:255',
            'wird_custom_sound_url' => 'nullable|string|max:500',
            'mushaf_bookmark_page' => 'nullable|integer|min:1|max:604',
            'sunnah_monday_thursday_enabled' => 'nullable|boolean',
            'sunnah_white_days_enabled' => 'nullable|boolean',
            'sunnah_friday_eve_enabled' => 'nullable|boolean',
            'sunnah_suhoor_enabled' => 'nullable|boolean',
            'sunnah_suhoor_minutes_before_fajr' => 'nullable|integer|min:15|max:120',
            'sunnah_evening_reminder_time' => 'nullable|string|max:8',
            'sunnah_kahf_friday_enabled' => 'nullable|boolean',
            'sunnah_arafah_ashura_enabled' => 'nullable|boolean',
            'khatmah_daily_reminder_enabled' => 'nullable|boolean',
            'wird_overdue_reminder_enabled' => 'nullable|boolean',
            'hadith_treasures_daily_enabled' => 'nullable|boolean',
            'hadith_treasures_sunrise_sunset_enabled' => 'nullable|boolean',
            'hadith_treasures_daily_time' => 'nullable|string|max:8',
            'hadith_treasures_selected_ids' => 'nullable|array',
            'hadith_treasures_selected_ids.*' => 'string|max:64',
        ]);

        $settings = PrayerSetting::firstOrNew(['user_id' => $user->id]);
        $settings->fill($validated);
        $settings->save();

        return response()->json([
            'status' => true,
            'message' => 'تم حفظ إعدادات الأذان والصلاة بنجاح',
            'data' => new PrayerSettingResource($settings),
        ]);
    }

    public function uploadCustomAudio(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'slot' => 'required|string|in:azan,pre',
            'display_name' => 'nullable|string|max:255',
            'audio' => 'required|file|mimes:mp3,wav,m4a,aac,ogg|max:15360',
        ]);

        $slot = $validated['slot'];
        $file = $request->file('audio');
        $ext = $file->getClientOriginalExtension() ?: 'mp3';
        $dir = "prayer_audio/{$user->id}";
        $filename = "{$slot}_" . time() . ".{$ext}";

        $path = $file->storeAs($dir, $filename, 'public');
        $publicUrl = asset('storage/' . $path);
        $displayName = $validated['display_name'] ?? $file->getClientOriginalName();

        $settings = PrayerSetting::firstOrNew(['user_id' => $user->id]);
        if ($slot === 'azan') {
            $settings->azan_voice = 'custom';
            $settings->custom_azan_name = $displayName;
            $settings->custom_azan_url = $publicUrl;
        } else {
            $settings->pre_prayer_sound = 'custom';
            $settings->custom_pre_sound_name = $displayName;
            $settings->custom_pre_sound_url = $publicUrl;
        }
        $settings->save();

        UserCustomAudio::create([
            'user_id' => $user->id,
            'category' => $slot,
            'display_name' => $displayName,
            'file_path' => $path,
            'public_url' => $publicUrl,
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تم رفع الصوت المخصص وربطه بحسابك بنجاح',
            'data' => new PrayerSettingResource($settings),
        ]);
    }
}
