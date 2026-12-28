<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProtectionResource;
use App\Models\ProtectionEvent;
use App\Models\ProtectionSetting;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProtectionController extends Controller
{
    private const NULLABLE_COLUMNS = [
        'temptation_apps',
        'custom_websites',
        'custom_keywords',
    ];

    private function defaultAttributes(): array
    {
        return [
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
        ];
    }

    private function findOrCreateSettings(int $userId): ProtectionSetting
    {
        try {
            return ProtectionSetting::firstOrCreate(
                ['user_id' => $userId],
                $this->defaultAttributes()
            );
        } catch (QueryException) {
            return ProtectionSetting::where('user_id', $userId)->firstOrFail();
        }
    }

    private function temptationAppItemRule(): \Closure
    {
        return function (string $attribute, mixed $value, \Closure $fail): void {
            if (is_string($value)) {
                if (mb_strlen($value) > 150) {
                    $fail('اسم التطبيق طويل جداً (الحد الأقصى 150 حرفاً).');
                }
                return;
            }

            if (is_array($value)) {
                if (count($value) === 0 || count($value) > 20) {
                    $fail('بيانات التطبيق غير صالحة.');
                    return;
                }
                foreach ($value as $k => $v) {
                    if (!is_string($k) || mb_strlen($k) > 64) {
                        $fail('مفاتيح بيانات التطبيق غير صالحة.');
                        return;
                    }
                    if (is_array($v)) {
                        $allowedArrayKeys = [
                            'associatedDomains',
                            'associated_domains',
                            'associatedKeywords',
                            'associated_keywords',
                        ];
                        if (!in_array($k, $allowedArrayKeys, true) || count($v) > 50) {
                            $fail('مصفوفة بيانات التطبيق غير مسموح بها أو تتجاوز الحد الأقصى.');
                            return;
                        }
                        foreach ($v as $item) {
                            if (!is_string($item) || mb_strlen($item) > 150) {
                                $fail('يجب أن تكون عناصر النطاقات والكلمات نصية وبحد أقصى 150 حرفاً.');
                                return;
                            }
                        }
                        continue;
                    }
                    if ($v !== null && !is_scalar($v)) {
                        $fail('قيم بيانات التطبيق يجب أن تكون نصية أو رقمية أو منطقية.');
                        return;
                    }
                    if (is_string($v) && mb_strlen($v) > 255) {
                        $fail('إحدى قيم بيانات التطبيق تتجاوز الطول المسموح.');
                        return;
                    }
                }
                return;
            }

            $fail('يجب أن يكون عنصر التطبيق نصاً أو كائناً منظماً.');
        };
    }

    public function getSettings(Request $request): JsonResponse
    {
        $user = $request->user();
        $settings = $this->findOrCreateSettings($user->id);

        return response()->json([
            'status' => true,
            'message' => 'تم استرجاع إعدادات الحماية بنجاح',
            'data' => new ProtectionResource($settings),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();
        $appItemRule = $this->temptationAppItemRule();

        $validated = $request->validate([
            'is_web_protection_enabled' => 'nullable|boolean',
            'is_app_protection_enabled' => 'nullable|boolean',
            'is_keyword_filtering_enabled' => 'nullable|boolean',
            'block_social_during_prayer' => 'nullable|boolean',
            'prayer_block_duration_minutes' => 'nullable|integer|min:5|max:120',
            'block_social_during_wird' => 'nullable|boolean',
            'social_reminder_interval_minutes' => 'nullable|integer|min:1|max:40',
            'preferred_dns_provider' => 'nullable|string|in:cloudflare_family,cleanbrowsing_family,adguard_family',
            'block_duration_minutes' => 'nullable|integer|min:0|max:1440',
            'temptation_apps' => 'nullable|array|max:200',
            'temptation_apps.*' => [$appItemRule],
            'custom_websites' => 'nullable|array|max:200',
            'custom_websites.*' => 'string|max:255',
            'custom_keywords' => 'nullable|array|max:200',
            'custom_keywords.*' => 'string|max:150',
        ]);

        // Strip explicit null values for NOT NULL columns to prevent SQL 500s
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
            'message' => 'تم تحديث إعدادات درع الحماية بنجاح',
            'data' => new ProtectionResource($settings->fresh()),
        ]);
    }

    public function syncProtection(Request $request): JsonResponse
    {
        $user = $request->user();
        $appItemRule = $this->temptationAppItemRule();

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
            'settings.block_duration_minutes' => 'nullable|integer|min:0|max:1440',
            'settings.temptation_apps' => 'nullable|array|max:200',
            'settings.temptation_apps.*' => [$appItemRule],
            'settings.custom_websites' => 'nullable|array|max:200',
            'settings.custom_websites.*' => 'string|max:255',
            'settings.custom_keywords' => 'nullable|array|max:200',
            'settings.custom_keywords.*' => 'string|max:150',
        ]);

        $settingsData = $validated['settings'];

        // Preserve existing values for omitted fields and strip explicit nulls on NOT NULL columns
        $filtered = [];
        foreach ($settingsData as $key => $value) {
            if ($value === null && !in_array($key, self::NULLABLE_COLUMNS, true)) {
                continue;
            }
            $filtered[$key] = $value;
        }

        $settings = $this->findOrCreateSettings($user->id);
        if (!empty($filtered)) {
            $settings->fill($filtered);
            $settings->save();
        }

        return response()->json([
            'status' => true,
            'message' => 'تم مزامنة درع الحماية والمصيدة الشخصية بنجاح',
            'data' => new ProtectionResource($settings->fresh()),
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
            'client_event_id' => 'nullable|string|max:64',
        ]);

        $clientEventId = isset($validated['client_event_id']) && trim($validated['client_event_id']) !== ''
            ? trim($validated['client_event_id'])
            : null;
        $eventDate = $user->parseUserDate($validated['event_date'] ?? null);

        if ($clientEventId !== null) {
            try {
                $event = ProtectionEvent::firstOrCreate(
                    [
                        'user_id' => $user->id,
                        'client_event_id' => $clientEventId,
                    ],
                    [
                        'event_date' => $eventDate,
                        'event_type' => $validated['event_type'],
                        'target' => $validated['target'] ?? null,
                        'category' => $validated['category'] ?? 'research_site',
                        'was_blocked' => $validated['was_blocked'] ?? true,
                    ]
                );
            } catch (QueryException) {
                $event = ProtectionEvent::where('user_id', $user->id)
                    ->where('client_event_id', $clientEventId)
                    ->firstOrFail();
            }
        } else {
            $event = ProtectionEvent::create([
                'user_id' => $user->id,
                'event_date' => $eventDate,
                'event_type' => $validated['event_type'],
                'target' => $validated['target'] ?? null,
                'category' => $validated['category'] ?? 'research_site',
                'was_blocked' => $validated['was_blocked'] ?? true,
            ]);
        }

        AnalyticsController::forgetUserCache($user->id);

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
                'client_event_id' => $event->client_event_id,
            ],
        ], 201);
    }
}
