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
            'wird_custom_sound_name' => 'nullable|string|max:255',
            'wird_custom_sound_url' => 'nullable|string|max:500',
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
