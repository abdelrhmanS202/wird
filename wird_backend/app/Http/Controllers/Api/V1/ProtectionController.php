<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProtectionResource;
use App\Models\ProtectionEvent;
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
            'data' => new ProtectionResource($settings),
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
            'temptation_apps.*' => 'string|max:100',
            'custom_websites' => 'nullable|array',
            'custom_websites.*' => 'string|max:255',
            'custom_keywords' => 'nullable|array',
            'custom_keywords.*' => 'string|max:100',
        ]);

        $settings = ProtectionSetting::firstOrNew(['user_id' => $user->id]);
        $settings->fill($validated);
        $settings->save();

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث إعدادات درع الحماية بنجاح',
            'data' => new ProtectionResource($settings),
        ]);
    }

    public function syncProtection(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'settings' => 'required|array',
            'settings.is_web_protection_enabled' => 'nullable|boolean',
            'settings.is_app_protection_enabled' => 'nullable|boolean',
            'settings.is_keyword_filtering_enabled' => 'nullable|boolean',
            'settings.block_social_during_prayer' => 'nullable|boolean',
            'settings.prayer_block_duration_minutes' => 'nullable|integer|min:5|max:120',
            'settings.block_social_during_wird' => 'nullable|boolean',
            'settings.social_reminder_interval_minutes' => 'nullable|integer|min:1|max:40',
            'settings.preferred_dns_provider' => 'nullable|string|in:cloudflare_family,cleanbrowsing_family,adguard_family',
            'settings.block_duration_minutes' => 'nullable|integer|min:0',
            'settings.temptation_apps' => 'nullable|array',
            'settings.custom_websites' => 'nullable|array',
            'settings.custom_keywords' => 'nullable|array',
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
            'data' => new ProtectionResource($settings),
        ]);
    }

    public function logEvent(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'event_type' => 'required|string|in:blocked_search,blocked_site,blocked_app,temptation_attempt',
            'target' => 'nullable|string|max:255',
            'category' => 'nullable|string|max:50',
            'was_blocked' => 'nullable|boolean',
            'event_date' => 'nullable|date',
        ]);

        $event = ProtectionEvent::create([
            'user_id' => $user->id,
            'event_date' => $validated['event_date'] ?? $user->userDateString(),
            'event_type' => $validated['event_type'],
            'target' => $validated['target'] ?? null,
            'category' => $validated['category'] ?? 'research_site',
            'was_blocked' => $validated['was_blocked'] ?? true,
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل حدث الحماية بنجاح',
            'data' => [
                'id' => $event->id,
                'event_date' => $event->event_date?->toDateString(),
                'event_type' => $event->event_type,
                'target' => $event->target,
                'category' => $event->category,
                'was_blocked' => $event->was_blocked,
            ],
        ], 201);
    }
}
