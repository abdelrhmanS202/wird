<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Wird\LogWirdProgressRequest;
use App\Http\Requests\Wird\StoreWirdRequest;
use App\Http\Requests\Wird\UpdateWirdRequest;
use App\Http\Resources\WirdLogResource;
use App\Http\Resources\WirdResource;
use App\Models\Wird;
use App\Models\WirdLog;
use App\Services\WirdScheduleValidator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WirdController extends Controller
{
    public function __construct(
        private readonly WirdScheduleValidator $scheduleValidator
    ) {}
    private const NULLABLE_COLUMNS = [
        'fixed_time',
        'prayer_name',
        'alert_sound_raw',
        'custom_sound_name',
        'selected_days',
        'media_link',
    ];

    private function filterUpdatableAttributes(array $validated): array
    {
        unset($validated['prayer_times']);
        $filtered = [];
        foreach ($validated as $key => $value) {
            if ($value === null && !in_array($key, self::NULLABLE_COLUMNS, true)) {
                continue;
            }
            $filtered[$key] = $value;
        }
        return $filtered;
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        $wirds = $user->wirds()
            ->where('is_active', true)
            ->latest('updated_at')
            ->get();

        // Check if completed today using indexed compound query
        $completedWirdIds = WirdLog::where('user_id', $user->id)
            ->where('log_date', $today)
            ->pluck('wird_id')
            ->filter()
            ->unique()
            ->toArray();

        $wirds->each(function ($wird) use ($completedWirdIds) {
            $wird->is_completed_today = in_array($wird->id, $completedWirdIds);
        });

        return response()->json([
            'status' => true,
            'data' => WirdResource::collection($wirds),
        ]);
    }

    public function logs(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'limit' => 'nullable|integer|min:1|max:100',
            'wird_id' => 'nullable|integer|min:1',
            'khatmah_id' => 'nullable|integer|min:1',
        ]);
        $limit = (int) ($validated['limit'] ?? 20);

        $logsQuery = WirdLog::where('user_id', $user->id)
            ->when(isset($validated['wird_id']), fn($q) => $q->where('wird_id', $validated['wird_id']))
            ->when(isset($validated['khatmah_id']), fn($q) => $q->where('khatmah_id', $validated['khatmah_id']))
            ->orderBy('log_date', 'desc')
            ->orderBy('id', 'desc');

        $paginated = $logsQuery->paginate($limit);

        return response()->json([
            'status' => true,
            'data' => WirdLogResource::collection($paginated->items()),
            'pagination' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'total' => $paginated->total(),
                'per_page' => $paginated->perPage(),
            ],
        ]);
    }

    public function store(StoreWirdRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $cleanTitle = trim($validated['title']);
        $wType = strtolower(trim($validated['type']));

        // Only update in-place if an active wird already exists with BOTH the same type and exact title
        $existing = $request->user()->wirds()
            ->where('is_active', true)
            ->where('type', $wType)
            ->where('title', $cleanTitle)
            ->first();

        if ($existing) {
            // Validation against scheduling conflicts on update
            if ($conflictError = $this->scheduleValidator->validate($request, $request->user(), $existing)) {
                return response()->json([
                    'status' => false,
                    'message' => $conflictError,
                ], 422);
            }

            $existing->update($this->filterUpdatableAttributes($validated));
            AnalyticsController::forgetUserCache($request->user()->id);
            return response()->json([
                'status' => true,
                'message' => 'تم تحديث الورد بنجاح',
                'data' => new WirdResource($existing->fresh()),
            ], 200);
        }

        // Validation against scheduling conflicts
        if ($conflictError = $this->scheduleValidator->validate($request, $request->user())) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $wird = $request->user()->wirds()->create([
            'title' => $cleanTitle,
            'type' => $wType,
            'schedule_type' => $validated['schedule_type'] ?? 'fixed_time',
            'fixed_time' => $validated['fixed_time'] ?? '08:00',
            'prayer_name' => $validated['prayer_name'] ?? null,
            'offset_minutes' => $validated['offset_minutes'] ?? 0,
            'pre_alarm_minutes' => $validated['pre_alarm_minutes'] ?? 10,
            'sleep_guard_mode' => $validated['sleep_guard_mode'] ?? 'auto_block',
            'sleep_snooze_minutes' => $validated['sleep_snooze_minutes'] ?? 10,
            'block_social_media' => $validated['block_social_media'] ?? ($wType === 'sleep'),
            'block_before_minutes' => $validated['block_before_minutes'] ?? 0,
            'alert_sound_raw' => $validated['alert_sound_raw'] ?? null,
            'alert_ring_mode' => $validated['alert_ring_mode'] ?? 'app_sound',
            'ring_on_silent' => $validated['ring_on_silent'] ?? false,
            'boost_volume' => $validated['boost_volume'] ?? false,
            'custom_sound_name' => $validated['custom_sound_name'] ?? null,
            'target_units' => $validated['target_units'] ?? 1,
            'unit_label' => $validated['unit_label'] ?? 'صفحة',
            'frequency' => $validated['frequency'] ?? 'daily',
            'selected_days' => $validated['selected_days'] ?? null,
            'duration_plan' => $validated['duration_plan'] ?? 'lifetime',
            'media_link' => $validated['media_link'] ?? null,
            'current_page' => $validated['current_page'] ?? 1,
            'pending_physical_pledge' => false,
            'is_active' => true,
        ]);

        AnalyticsController::forgetUserCache($request->user()->id);

        return response()->json([
            'status' => true,
            'message' => 'تم إنشاء الورد بنجاح',
            'data' => new WirdResource($wird),
        ], 201);
    }

    public function update(UpdateWirdRequest $request, $id): JsonResponse
    {
        $wird = $request->user()->wirds()->find($id);
        if (!$wird) {
            return response()->json([
                'status' => false,
                'message' => 'الورد المحدد غير موجود أو غير تابع لهذا الحساب',
            ], 404);
        }

        $validated = $request->validated();

        // Validation against scheduling conflicts on update
        if ($conflictError = $this->scheduleValidator->validate($request, $request->user(), $wird)) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $filtered = $this->filterUpdatableAttributes($validated);
        if (isset($filtered['title'])) {
            $filtered['title'] = trim($filtered['title']);
        }
        if (isset($filtered['type'])) {
            $filtered['type'] = strtolower(trim($filtered['type']));
        }
        if (!empty($filtered)) {
            $wird->update($filtered);
        }

        AnalyticsController::forgetUserCache($request->user()->id);

        return response()->json([
            'status' => true,
            'message' => 'تم تعديل الورد بنجاح',
            'data' => new WirdResource($wird->fresh()),
        ]);
    }

    public function toggleComplete(Request $request, $id): JsonResponse
    {
        $user = $request->user();
        $userId = $user->id;
        $today = $user->userDateString();

        $response = DB::transaction(function () use ($id, $userId, $today) {
            $wird = Wird::where('user_id', $userId)
                ->where('id', $id)
                ->lockForUpdate()
                ->first();

            if (!$wird) {
                return response()->json([
                    'status' => false,
                    'message' => 'الورد غير موجود',
                ], 404);
            }

            $deletedCount = WirdLog::where('user_id', $userId)
                ->where('wird_id', $wird->id)
                ->where('log_date', $today)
                ->delete();

            if ($deletedCount > 0) {
                $completed = false;
                $msg = 'تم إلغاء تحديد الورد لليوم';
            } else {
                WirdLog::create([
                    'user_id' => $userId,
                    'wird_id' => $wird->id,
                    'log_date' => $today,
                    'actual_units' => $wird->target_units,
                    'bonus_units' => 0,
                    'reading_mode' => 'in_app',
                ]);
                $completed = true;
                $msg = 'ما شاء الله! تم إنجاز الورد بنجاح';
            }

            return response()->json([
                'status' => true,
                'message' => $msg,
                'is_completed_today' => $completed,
            ]);
        });

        if ($response->getStatusCode() === 200) {
            AnalyticsController::forgetUserCache($userId);
        }

        return $response;
    }

    public function logProgress(LogWirdProgressRequest $request, $id): JsonResponse
    {
        $user = $request->user();
        $userId = $user->id;
        $today = $user->userDateString();
        $validated = $request->validated();

        return DB::transaction(function () use ($id, $userId, $today, $validated) {
            $wird = Wird::where('user_id', $userId)
                ->where('id', $id)
                ->lockForUpdate()
                ->first();

            if (!$wird) {
                return response()->json([
                    'status' => false,
                    'message' => 'الورد غير موجود أو غير تابع لهذا الحساب',
                ], 404);
            }

            $maxPage = ($wird->type === 'quran') ? 604 : 10000;
            if ($validated['from_page'] > $maxPage || $validated['to_page'] > $maxPage) {
                return response()->json([
                    'status' => false,
                    'message' => "رقم الصفحة يتجاوز الحد الأقصى المسموح به ({$maxPage}).",
                ], 422);
            }

            $pagesRead = max(1, $validated['to_page'] - $validated['from_page'] + 1);

            // Calculate units read so far today across previous sessions
            $todayReadSoFar = WirdLog::where('user_id', $userId)
                ->where('wird_id', $wird->id)
                ->where('log_date', $today)
                ->sum('actual_units');

            $newTotalToday = $todayReadSoFar + $pagesRead;
            $bonus = $newTotalToday > $wird->target_units
                ? max(0, $newTotalToday - max($wird->target_units, $todayReadSoFar))
                : 0;

            // Record this reading session without erasing earlier logs
            $log = WirdLog::create([
                'user_id' => $userId,
                'wird_id' => $wird->id,
                'log_date' => $today,
                'from_page' => $validated['from_page'],
                'to_page' => $validated['to_page'],
                'actual_units' => $pagesRead,
                'bonus_units' => $bonus,
                'reading_mode' => $validated['reading_mode'] ?? 'in_app',
                'notes' => $validated['notes'] ?? null,
            ]);

            // Wrap recurring Quran wird back to page 1 after finishing page 604; never rewind mid-mushaf
            if ($wird->type === 'quran' && $validated['to_page'] >= 604) {
                $resolvedCurrentPage = 1;
            } else {
                $nextPage = min($maxPage, $validated['to_page'] + 1);
                $resolvedCurrentPage = max((int) $wird->current_page, $nextPage);
            }
            $wird->update([
                'current_page' => $resolvedCurrentPage,
                'pending_physical_pledge' => false,
            ]);

            AnalyticsController::forgetUserCache($userId);

            return response()->json([
                'status' => true,
                'message' => 'تقبل الله طاعتكم! تم تسجيل ورد اليوم بنجاح مبارك',
                'data' => [
                    'wird' => new WirdResource($wird->fresh()),
                    'log' => new WirdLogResource($log),
                    'pages_read' => $pagesRead,
                    'bonus_units' => $bonus,
                    'next_start_page' => $resolvedCurrentPage,
                ],
                'is_completed_today' => true,
            ]);
        });
    }

    public function setPendingPledge(Request $request, $id): JsonResponse
    {
        $wird = $request->user()->wirds()->find($id);
        if (!$wird) {
            return response()->json([
                'status' => false,
                'message' => 'الورد غير موجود',
            ], 404);
        }

        $validated = $request->validate([
            'pending' => 'required|boolean',
        ]);

        $wird->update([
            'pending_physical_pledge' => $validated['pending'],
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث حالة الورد',
            'data' => new WirdResource($wird),
        ]);
    }

    public function destroy(Request $request, $id): JsonResponse
    {
        $wird = $request->user()->wirds()->find($id);
        if (!$wird) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر العثور على الورد المطلوب حذفه',
            ], 404);
        }

        $wird->delete();
        AnalyticsController::forgetUserCache($request->user()->id);

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الورد بنجاح',
        ]);
    }

    public function destroyAll(Request $request): JsonResponse
    {
        $request->user()->wirds()->delete();
        AnalyticsController::forgetUserCache($request->user()->id);

        return response()->json([
            'status' => true,
            'message' => 'تم حذف جميع الأوراد بنجاح',
        ]);
    }
}
