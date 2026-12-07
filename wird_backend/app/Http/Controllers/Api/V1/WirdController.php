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
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WirdController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        // 1. Automatic Deduplication for user's active wirds
        $allActive = $user->wirds()
            ->where('is_active', true)
            ->latest('updated_at')
            ->get();

        $seenKeys = [];
        $duplicateIds = [];
        $uniqueWirds = collect();

        foreach ($allActive as $wird) {
            $type = strtolower(trim($wird->type));
            $cleanTitle = mb_strtolower(trim($wird->title));
            // Key based on core type (quran, adhkar, hadith, sleep, reading) or type + title
            if (in_array($type, ['quran', 'adhkar', 'hadith', 'sleep', 'reading'])) {
                $uniqueKey = $type;
            } else {
                $uniqueKey = $type . ':' . $cleanTitle;
            }

            if (isset($seenKeys[$uniqueKey])) {
                $duplicateIds[] = $wird->id;
            } else {
                $seenKeys[$uniqueKey] = true;
                $uniqueWirds->push($wird);
            }
        }

        if (!empty($duplicateIds)) {
            $user->wirds()->whereIn('id', $duplicateIds)->delete();
        }

        $wirds = $uniqueWirds;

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
        $limit = min(100, max(1, (int) $request->input('limit', 20)));

        $logsQuery = WirdLog::where('user_id', $user->id)
            ->when($request->filled('wird_id'), fn($q) => $q->where('wird_id', $request->input('wird_id')))
            ->when($request->filled('khatmah_id'), fn($q) => $q->where('khatmah_id', $request->input('khatmah_id')))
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

        // Check if an active wird already exists with that title or core type
        $existing = $request->user()->wirds()
            ->where('is_active', true)
            ->where(function ($q) use ($wType, $cleanTitle) {
                $q->where('title', $cleanTitle);
                if (in_array($wType, ['quran', 'adhkar', 'hadith', 'sleep', 'reading'])) {
                    $q->orWhere('type', $wType);
                }
            })
            ->first();

        if ($existing) {
            // Validation against scheduling conflicts on update
            if ($conflictError = $this->validateWirdSchedule($request, $existing->id)) {
                return response()->json([
                    'status' => false,
                    'message' => $conflictError,
                ], 422);
            }

            $existing->update($validated);
            return response()->json([
                'status' => true,
                'message' => 'تم تحديث الورد بنجاح',
                'data' => new WirdResource($existing->fresh()),
            ], 200);
        }

        // Validation against scheduling conflicts
        if ($conflictError = $this->validateWirdSchedule($request)) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $wird = $request->user()->wirds()->create([
            'title' => $validated['title'],
            'type' => $validated['type'],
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
            'ring_on_silent' => $validated['ring_on_silent'] ?? true,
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
        if ($conflictError = $this->validateWirdSchedule($request, $wird->id)) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $wird->update($validated);

        return response()->json([
            'status' => true,
            'message' => 'تم تعديل الورد بنجاح',
            'data' => new WirdResource($wird->fresh()),
        ]);
    }

    public function toggleComplete(Request $request, $id): JsonResponse
    {
        $wird = $request->user()->wirds()->find($id);
        if (!$wird) {
            return response()->json([
                'status' => false,
                'message' => 'الورد غير موجود',
            ], 404);
        }

        $user = $request->user();
        $userId = $user->id;
        $today = $user->userDateString();

        return DB::transaction(function () use ($wird, $userId, $today) {
            $existingLog = WirdLog::where('user_id', $userId)
                ->where('wird_id', $wird->id)
                ->where('log_date', $today)
                ->first();

            if ($existingLog) {
                $existingLog->delete();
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
    }

    public function logProgress(LogWirdProgressRequest $request, $id): JsonResponse
    {
        $wird = $request->user()->wirds()->find($id);
        if (!$wird) {
            return response()->json([
                'status' => false,
                'message' => 'الورد غير موجود أو غير تابع لهذا الحساب',
            ], 404);
        }

        $maxPage = ($wird->type === 'quran') ? 604 : 10000;
        $validated = $request->validated();

        $user = $request->user();
        $userId = $user->id;
        $today = $user->userDateString();
        $pagesRead = max(1, $validated['to_page'] - $validated['from_page'] + 1);

        return DB::transaction(function () use ($wird, $userId, $today, $pagesRead, $validated, $maxPage) {
            // Lock and calculate units read so far today across previous sessions
            $todayReadSoFar = WirdLog::where('user_id', $userId)
                ->where('wird_id', $wird->id)
                ->where('log_date', $today)
                ->sum('actual_units');

            $newTotalToday = $todayReadSoFar + $pagesRead;
            $bonus = $newTotalToday > $wird->target_units
                ? max(0, $newTotalToday - max($wird->target_units, $todayReadSoFar))
                : 0;

            // Record this reading session without erasing morning logs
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

            // Next time starts from to_page + 1
            $nextPage = min($maxPage, $validated['to_page'] + 1);
            $wird->update([
                'current_page' => $nextPage,
                'pending_physical_pledge' => false,
            ]);

            return response()->json([
                'status' => true,
                'message' => 'تقبل الله طاعتكم! تم تسجيل ورد اليوم بنجاح مبارك',
                'data' => [
                    'wird' => new WirdResource($wird->fresh()),
                    'log' => new WirdLogResource($log),
                    'pages_read' => $pagesRead,
                    'bonus_units' => $bonus,
                    'next_start_page' => $nextPage,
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

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الورد بنجاح',
        ]);
    }

    public function destroyAll(Request $request): JsonResponse
    {
        $request->user()->wirds()->delete();

        return response()->json([
            'status' => true,
            'message' => 'تم حذف جميع الأوراد بنجاح',
        ]);
    }

    /**
     * Circular difference in minutes on a 24-hour clock (0 to 1440).
     * Correctly handles circular midnight transitions (e.g. 23:55 to 00:05 is 10 minutes).
     */
    private function circularMinuteDiff(int $m1, int $m2): int
    {
        $diff = abs($m1 - $m2);
        return min($diff, 1440 - $diff);
    }

    private function timeToMinutes(?string $timeStr): ?int
    {
        if (!$timeStr) return null;
        $parts = explode(':', $timeStr);
        if (count($parts) < 2) return null;
        return intval($parts[0]) * 60 + intval($parts[1]);
    }

    private function validateWirdSchedule(Request $request, ?int $currentWirdId = null): ?string
    {
        $scheduleType = $request->input('schedule_type', 'fixed_time');
        $fixedTime = $request->input('fixed_time');
        $offsetMinutes = intval($request->input('offset_minutes', 0));
        $user = $request->user();

        if ($scheduleType === 'prayer_linked') {
            if ($offsetMinutes < 0) {
                return "يجب أن يكون وقت الورد بعد الأذان أو محدداً بدقة 🕌";
            }
            return null;
        }

        if ($scheduleType === 'fixed_time' && $fixedTime) {
            $wirdMinutes = $this->timeToMinutes($fixedTime);
            if ($wirdMinutes === null) return null;

            // Fetch other active wirds for this user only
            $otherWirds = $user->wirds()
                ->where('is_active', true)
                ->when($currentWirdId, fn($q) => $q->where('id', '!=', $currentWirdId))
                ->get();

            // 1. Conflict with another fixed-time wird within 15 minutes (with proper circular midnight math)
            foreach ($otherWirds as $other) {
                if ($other->schedule_type === 'fixed_time' && $other->fixed_time) {
                    $otherMin = $this->timeToMinutes($other->fixed_time);
                    if ($otherMin !== null && $this->circularMinuteDiff($wirdMinutes, $otherMin) < 15) {
                        return "يوجد تعارض في الموعد مع ورد «{$other->title}» المجدول في تمام الساعة {$other->fixed_time}. يرجى ترك فارق زمني ربع ساعة على الأقل بين الأوراد.";
                    }
                }
            }

            // 2. Conflict with prayer times if provided by client (with circular midnight math)
            $prayerTimes = $request->input('prayer_times');
            if ($prayerTimes && is_array($prayerTimes)) {
                $prayerNamesArabic = [
                    'fajr' => 'الفجر',
                    'dhuhr' => 'الظهر',
                    'asr' => 'العصر',
                    'maghrib' => 'المغرب',
                    'isha' => 'العشاء'
                ];
                foreach ($prayerNamesArabic as $pKey => $pArabic) {
                    if (isset($prayerTimes[$pKey])) {
                        $pMin = $this->timeToMinutes($prayerTimes[$pKey]);
                        if ($pMin !== null && $this->circularMinuteDiff($wirdMinutes, $pMin) < 15) {
                            $suggestedMin = ($pMin + 15) % 1440;
                            $sH = intval(floor($suggestedMin / 60));
                            $sM = $suggestedMin % 60;
                            $suggestedStr = sprintf("%02d:%02d", $sH, $sM);
                            return "يوجد تعارض مع موعد صلاة {$pArabic} (الساعة {$prayerTimes[$pKey]}). يجب ترك ربع ساعة على الأقل بعد الأذان لأداء الصلاة والسنن (الموعد المقترح: بعد {$suggestedStr}).";
                        }
                    }
                }
            }
        }

        return null;
    }
}
