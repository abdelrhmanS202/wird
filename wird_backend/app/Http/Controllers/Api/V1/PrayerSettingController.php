<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\PrayerSettingResource;
use App\Models\PrayerSetting;
use App\Models\UserCustomAudio;
use App\Services\AudioUploadService;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PrayerSettingController extends Controller
{
    private const NULLABLE_COLUMNS = [
        'custom_azan_name',
        'custom_azan_url',
        'custom_pre_sound_name',
        'custom_pre_sound_url',
        'azan_enabled_prayers',
        'fajr_azan_voice',
        'latitude',
        'longitude',
        'full_address',
        'general_dhikr_quiet_start',
        'general_dhikr_quiet_end',
        'general_dhikr_sound_id',
        'general_dhikr_custom_sound_name',
        'general_dhikr_custom_sound_url',
        'wird_custom_sound_name',
        'wird_custom_sound_url',
        'mushaf_bookmark_page',
        'mushaf_bookmarks',
        'hadith_treasures_selected_ids',
    ];

    public function __construct(
        private readonly AudioUploadService $audioUploadService
    ) {}

    private function defaultAttributes(): array
    {
        return [
            'azan_voice' => 'naqshbandi',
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
            'ring_on_silent' => false,
            'flip_to_silence' => true,
            'use_fajr_special_azan' => true,
            'fajr_azan_voice' => null,
            'fajr_pre_prayer_sound' => 'fajr_dedicated',
            'city' => 'العاشر من رمضان',
            'country' => 'مصر',
            'calculation_method' => 5,
            'use_gps' => false,
            'general_dhikr_enabled' => false,
            'general_dhikr_interval_minutes' => 60,
            'general_dhikr_phrase_mode' => 'auto',
            'general_dhikr_quiet_start' => '22:00',
            'general_dhikr_quiet_end' => '05:00',
            'general_dhikr_sound_id' => 'soft_chime',
            'general_dhikr_friday_enabled' => true,
            'general_dhikr_friday_thursday_night' => true,
            'general_dhikr_friday_interval_minutes' => 60,
            'general_dhikr_friday_sound_id' => 'yaaimsale',
            'sunnah_monday_thursday_enabled' => true,
            'sunnah_white_days_enabled' => true,
            'sunnah_friday_eve_enabled' => true,
            'sunnah_suhoor_enabled' => true,
            'sunnah_suhoor_minutes_before_fajr' => 45,
            'sunnah_evening_reminder_time' => '21:00',
            'sunnah_kahf_friday_enabled' => true,
            'sunnah_arafah_ashura_enabled' => true,
            'khatmah_daily_reminder_enabled' => true,
            'wird_overdue_reminder_enabled' => true,
            'hadith_treasures_daily_enabled' => true,
            'hadith_treasures_sunrise_sunset_enabled' => true,
            'hadith_treasures_daily_time' => '15:30',
        ];
    }

    private function findOrCreateSettings(int $userId): PrayerSetting
    {
        try {
            return PrayerSetting::firstOrCreate(
                ['user_id' => $userId],
                $this->defaultAttributes()
            );
        } catch (QueryException) {
            return PrayerSetting::where('user_id', $userId)->firstOrFail();
        }
    }

    private function audioUrlRule(int $userId): \Closure
    {
        return function (string $attribute, mixed $value, \Closure $fail) use ($userId): void {
            if ($value === null || $value === '') {
                return;
            }
            if (!is_string($value)) {
                $fail('رابط الملف الصوتي غير صالح.');
                return;
            }

            // Reject path traversal sequences, backslashes, or encoded dots before parsing
            if (str_contains($value, '..') || str_contains($value, '\\') || preg_match('/%2e/i', $value)) {
                $fail('رابط الملف الصوتي غير صالح.');
                return;
            }

            $parsed = parse_url($value);
            if (
                !is_array($parsed)
                || empty($parsed['scheme'])
                || empty($parsed['host'])
                || empty($parsed['path'])
                || isset($parsed['query'])
                || isset($parsed['fragment'])
            ) {
                $fail('رابط الملف الصوتي غير صالح.');
                return;
            }

            $scheme = strtolower($parsed['scheme']);
            $host = strtolower($parsed['host']);
            $path = $parsed['path'];

            $appUrl = parse_url((string) config('app.url', 'https://wird.ordrna.com'));
            $appHost = strtolower((string) ($appUrl['host'] ?? ''));
            $appScheme = strtolower((string) ($appUrl['scheme'] ?? 'https'));

            $schemeAllowed = $scheme === 'https'
                || (in_array(app()->environment(), ['local', 'testing'], true) && $scheme === $appScheme);

            $hostMatches = $appHost !== '' && $host === $appHost;

            $pathAllowed = false;
            if (preg_match('#^/api/v1/custom-audios/(\d+)/stream$#', $path, $matches)) {
                $audioId = (int) $matches[1];
                $pathAllowed = UserCustomAudio::where('user_id', $userId)
                    ->where('id', $audioId)
                    ->exists();
            } elseif (preg_match('#^/storage/prayer_audio/' . $userId . '/[A-Za-z0-9_.-]+$#', $path)) {
                $pathAllowed = true;
            }

            if (!$schemeAllowed || !$hostMatches || !$pathAllowed) {
                $fail('يُسمح فقط بروابط الملفات الصوتية المرفوعة داخل التطبيق.');
            }
        };
    }

    public function getSettings(Request $request): JsonResponse
    {
        $user = $request->user();
        $settings = $this->findOrCreateSettings($user->id);

        return response()->json([
            'status' => true,
            'message' => 'تم استرجاع إعدادات الأذان والصلاة بنجاح',
            'data' => new PrayerSettingResource($settings),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();
        $audioUrlRule = $this->audioUrlRule($user->id);

        $validated = $request->validate([
            'azan_voice' => 'nullable|string|max:64',
            'pre_prayer_sound' => 'nullable|string|max:64',
            'custom_azan_name' => 'nullable|string|max:255',
            'custom_azan_url' => ['nullable', 'string', 'max:500', $audioUrlRule],
            'custom_pre_sound_name' => 'nullable|string|max:255',
            'custom_pre_sound_url' => ['nullable', 'string', 'max:500', $audioUrlRule],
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
            'general_dhikr_quiet_start' => ['nullable', 'string', 'regex:/^([01]\d|2[0-3]):[0-5]\d$/'],
            'general_dhikr_quiet_end' => ['nullable', 'string', 'regex:/^([01]\d|2[0-3]):[0-5]\d$/'],
            'general_dhikr_sound_id' => 'nullable|string|max:64',
            'general_dhikr_custom_sound_name' => 'nullable|string|max:255',
            'general_dhikr_custom_sound_url' => ['nullable', 'string', 'max:500', $audioUrlRule],
            'general_dhikr_friday_enabled' => 'nullable|boolean',
            'general_dhikr_friday_thursday_night' => 'nullable|boolean',
            'general_dhikr_friday_interval_minutes' => 'nullable|integer|min:15|max:360',
            'general_dhikr_friday_sound_id' => 'nullable|string|max:64',
            'wird_custom_sound_name' => 'nullable|string|max:255',
            'wird_custom_sound_url' => ['nullable', 'string', 'max:500', $audioUrlRule],
            'mushaf_bookmark_page' => 'nullable|integer|min:1|max:604',
            'mushaf_bookmarks' => 'nullable|array|max:200',
            'mushaf_bookmarks.*.id' => 'required|string|max:100',
            'mushaf_bookmarks.*.page_number' => 'required|integer|min:1|max:604',
            'mushaf_bookmarks.*.surah_name' => 'nullable|string|max:120',
            'mushaf_bookmarks.*.juz_number' => 'nullable|integer|min:1|max:30',
            'mushaf_bookmarks.*.label' => 'required|string|max:120',
            'mushaf_bookmarks.*.color_key' => 'nullable|string|max:32',
            'mushaf_bookmarks.*.note' => 'nullable|string|max:300',
            'mushaf_bookmarks.*.created_at' => 'nullable|string|max:64',
            'mushaf_bookmarks.*.updated_at' => 'nullable|string|max:64',
            'sunnah_monday_thursday_enabled' => 'nullable|boolean',
            'sunnah_white_days_enabled' => 'nullable|boolean',
            'sunnah_friday_eve_enabled' => 'nullable|boolean',
            'sunnah_suhoor_enabled' => 'nullable|boolean',
            'sunnah_suhoor_minutes_before_fajr' => 'nullable|integer|min:15|max:120',
            'sunnah_evening_reminder_time' => ['nullable', 'string', 'regex:/^([01]\d|2[0-3]):[0-5]\d$/'],
            'sunnah_kahf_friday_enabled' => 'nullable|boolean',
            'sunnah_arafah_ashura_enabled' => 'nullable|boolean',
            'khatmah_daily_reminder_enabled' => 'nullable|boolean',
            'wird_overdue_reminder_enabled' => 'nullable|boolean',
            'hadith_treasures_daily_enabled' => 'nullable|boolean',
            'hadith_treasures_sunrise_sunset_enabled' => 'nullable|boolean',
            'hadith_treasures_daily_time' => ['nullable', 'string', 'regex:/^([01]\d|2[0-3]):[0-5]\d$/'],
            'hadith_treasures_selected_ids' => 'nullable|array|max:100',
            'hadith_treasures_selected_ids.*' => 'string|max:64',
        ]);

        // Strip explicit null values for NOT NULL columns to prevent SQL constraint 500s
        $filtered = [];
        foreach ($validated as $key => $value) {
            if ($value === null && !in_array($key, self::NULLABLE_COLUMNS, true)) {
                continue;
            }
            $filtered[$key] = $value;
        }

        $settings = $this->findOrCreateSettings($user->id);
        $settings->fill($filtered);
        $settings->save();

        return response()->json([
            'status' => true,
            'message' => 'تم حفظ إعدادات الأذان والصلاة بنجاح',
            'data' => new PrayerSettingResource($settings->fresh()),
        ]);
    }

    public function uploadCustomAudio(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'slot' => 'required|string|in:azan,pre,fajr_azan,fajr_pre',
            'display_name' => 'nullable|string|max:255',
            'audio' => 'required|file|mimes:mp3,wav,m4a,aac,ogg,oga,mpeg,mpga|max:15360',
        ]);

        $slot = $validated['slot'];
        $stored = $this->audioUploadService->storeForUser(
            $user,
            $request->file('audio'),
            $slot,
            $validated['display_name'] ?? null,
            $slot
        );

        $settings = DB::transaction(function () use ($user, $slot, $stored) {
            $settings = $this->findOrCreateSettings($user->id);
            if ($slot === 'azan') {
                $settings->azan_voice = 'custom';
                $settings->custom_azan_name = $stored['display_name'];
                $settings->custom_azan_url = $stored['public_url'];
            } elseif ($slot === 'pre') {
                $settings->pre_prayer_sound = 'custom';
                $settings->custom_pre_sound_name = $stored['display_name'];
                $settings->custom_pre_sound_url = $stored['public_url'];
            } elseif ($slot === 'fajr_azan') {
                $settings->fajr_azan_voice = 'custom';
            } elseif ($slot === 'fajr_pre') {
                $settings->fajr_pre_prayer_sound = 'custom';
            }
            $settings->save();
            return $settings->fresh();
        });

        return response()->json([
            'status' => true,
            'message' => 'تم رفع الصوت المخصص وربطه بحسابك بنجاح',
            'data' => new PrayerSettingResource($settings),
        ]);
    }
}
