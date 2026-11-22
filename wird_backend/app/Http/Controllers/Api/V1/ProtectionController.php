<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\ProtectionSetting;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProtectionController extends Controller
{
    public function getSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $settings = ProtectionSetting::firstOrCreate(
            ['user_id' => $user->id],
            [
                'is_web_protection_enabled' => true,
                'is_app_protection_enabled' => true,
                'is_keyword_filtering_enabled' => true,
                'block_social_during_prayer' => true,
                'prayer_block_duration_minutes' => 30,
                'block_social_during_wird' => true,
                'social_reminder_interval_minutes' => 15,
                'preferred_dns_provider' => 'cloudflare_family',
                'block_duration_minutes' => 0,
                'temptation_apps' => [],
                'custom_websites' => [],
                'custom_keywords' => [],
            ]
        );

        return response()->json([
            'status' => true,
            'message' => 'تم استرجاع إعدادات الحماية بنجاح',
            'data' => $this->formatSettings($settings),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'is_web_protection_enabled' => 'nullable|boolean',
            'is_app_protection_enabled' => 'nullable|boolean',
            'is_keyword_filtering_enabled' => 'nullable|boolean',
            'block_social_during_prayer' => 'nullable|boolean',
            'prayer_block_duration_minutes' => 'nullable|integer|min:5|max:120',
            'block_social_during_wird' => 'nullable|boolean',
            'social_reminder_interval_minutes' => 'nullable|integer|min:1|max:40',
            'preferred_dns_provider' => 'nullable|string|in:cloudflare_family,cleanbrowsing_family,adguard_family',
            'block_duration_minutes' => 'nullable|integer|min:0',
            'temptation_apps' => 'nullable|array',
            'custom_websites' => 'nullable|array',
            'custom_keywords' => 'nullable|array',
        ]);

        $settings = ProtectionSetting::firstOrNew(['user_id' => $user->id]);
        $settings->fill($validated);
        $settings->save();

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث إعدادات درع الحماية بنجاح',
            'data' => $this->formatSettings($settings),
        ]);
    }

    public function syncProtection(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'settings' => 'required|array',
        ]);

        $settingsData = $validated['settings'];

        $settings = ProtectionSetting::updateOrCreate(
            ['user_id' => $user->id],
            [
                'is_web_protection_enabled' => $settingsData['is_web_protection_enabled'] ?? true,
                'is_app_protection_enabled' => $settingsData['is_app_protection_enabled'] ?? true,
                'is_keyword_filtering_enabled' => $settingsData['is_keyword_filtering_enabled'] ?? true,
                'block_social_during_prayer' => $settingsData['block_social_during_prayer'] ?? true,
                'prayer_block_duration_minutes' => $settingsData['prayer_block_duration_minutes'] ?? 30,
                'block_social_during_wird' => $settingsData['block_social_during_wird'] ?? true,
                'social_reminder_interval_minutes' => $settingsData['social_reminder_interval_minutes'] ?? 15,
                'preferred_dns_provider' => $settingsData['preferred_dns_provider'] ?? 'cloudflare_family',
                'block_duration_minutes' => $settingsData['block_duration_minutes'] ?? 0,
                'temptation_apps' => $settingsData['temptation_apps'] ?? [],
                'custom_websites' => $settingsData['custom_websites'] ?? [],
                'custom_keywords' => $settingsData['custom_keywords'] ?? [],
            ]
        );

        return response()->json([
            'status' => true,
            'message' => 'تم مزامنة درع الحماية والمصيدة الشخصية بنجاح',
            'data' => $this->formatSettings($settings),
        ]);
    }

    private function formatSettings(ProtectionSetting $s): array
    {
        return [
            'id' => $s->id,
            'user_id' => $s->user_id,
            'is_web_protection_enabled' => (bool) $s->is_web_protection_enabled,
            'is_app_protection_enabled' => (bool) $s->is_app_protection_enabled,
            'is_keyword_filtering_enabled' => (bool) $s->is_keyword_filtering_enabled,
            'block_social_during_prayer' => (bool) $s->block_social_during_prayer,
            'prayer_block_duration_minutes' => (int) $s->prayer_block_duration_minutes,
            'block_social_during_wird' => (bool) $s->block_social_during_wird,
            'social_reminder_interval_minutes' => (int) $s->social_reminder_interval_minutes,
            'preferred_dns_provider' => $s->preferred_dns_provider ?? 'cloudflare_family',
            'block_duration_minutes' => (int) $s->block_duration_minutes,
            'temptation_apps' => $s->temptation_apps ?? [],
            'custom_websites' => $s->custom_websites ?? [],
            'custom_keywords' => $s->custom_keywords ?? [],
            'updated_at' => $s->updated_at?->toISOString(),
        ];
    }
}
