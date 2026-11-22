<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Wird;
use App\Models\WirdLog;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WirdController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()?->id;

        $wirds = Wird::when($userId, fn($q) => $q->where('user_id', $userId))
            ->where('is_active', true)
            ->latest()
            ->get();

        // Check if completed today
        $today = Carbon::today()->toDateString();
        $completedWirdIds = WirdLog::when($userId, fn($q) => $q->where('user_id', $userId))
            ->where('log_date', $today)
            ->pluck('wird_id')
            ->filter()
            ->toArray();

        $data = $wirds->map(function ($wird) use ($completedWirdIds) {
            $array = $wird->toArray();
            $array['is_completed_today'] = in_array($wird->id, $completedWirdIds);
            return $array;
        });

        return response()->json([
            'status' => true,
            'data' => $data,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'type' => 'required|string|in:quran,reading,youtube,custom,hadith,sleep',
            'schedule_type' => 'nullable|string|in:fixed_time,prayer_linked',
            'fixed_time' => 'nullable|string',
            'prayer_name' => 'nullable|string',
            'offset_minutes' => 'nullable|integer',
            'pre_alarm_minutes' => 'nullable|integer',
            'target_units' => 'nullable|integer',
            'unit_label' => 'nullable|string',
            'frequency' => 'nullable|string',
            'selected_days' => 'nullable|array',
            'duration_plan' => 'nullable|string',
            'media_link' => 'nullable|string',
            'current_page' => 'nullable|integer',
        ]);

        $userId = $request->user()?->id;

        // Validation against scheduling conflicts (Prayer, Sleep limit, Overlaps, Athkar)
        if ($conflictError = $this->validateWirdSchedule($request)) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $wird = Wird::create([
            'user_id' => $userId,
            'title' => $validated['title'],
            'type' => $validated['type'],
            'schedule_type' => $validated['schedule_type'] ?? 'fixed_time',
            'fixed_time' => $validated['fixed_time'] ?? '08:00',
            'prayer_name' => $validated['prayer_name'] ?? null,
            'offset_minutes' => $validated['offset_minutes'] ?? 0,
            'pre_alarm_minutes' => $validated['pre_alarm_minutes'] ?? 10,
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
            'data' => $wird,
        ], 201);
    }

    public function update(Request $request, $id): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'sometimes|required|string|max:255',
            'type' => 'sometimes|required|string|in:quran,reading,youtube,custom,hadith,sleep',
            'schedule_type' => 'nullable|string|in:fixed_time,prayer_linked',
            'fixed_time' => 'nullable|string',
            'prayer_name' => 'nullable|string',
            'offset_minutes' => 'nullable|integer',
            'pre_alarm_minutes' => 'nullable|integer',
            'target_units' => 'nullable|integer',
            'unit_label' => 'nullable|string',
            'frequency' => 'nullable|string',
            'selected_days' => 'nullable|array',
            'duration_plan' => 'nullable|string',
            'media_link' => 'nullable|string',
            'current_page' => 'nullable|integer',
            'is_active' => 'nullable|boolean',
        ]);

        $wird = Wird::find($id);
        if (!$wird) {
            $wird = new Wird();
            $wird->id = $id;
            $wird->user_id = $request->user()?->id;
        }

        // Validation against scheduling conflicts on update
        if ($conflictError = $this->validateWirdSchedule($request, $wird->id)) {
            return response()->json([
                'status' => false,
                'message' => $conflictError,
            ], 422);
        }

        $wird->fill($validated);
        $wird->save();

        return response()->json([
            'status' => true,
            'message' => 'تم تعديل الورد بنجاح',
            'data' => $wird->fresh(),
        ]);
    }

    public function toggleComplete(Request $request, $id): JsonResponse
    {
        $wird = Wird::find($id);
        if (!$wird) {
            return response()->json([
                'status' => true,
                'message' => 'تم تحديد الورد',
                'is_completed_today' => true,
            ]);
        }

        $userId = $request->user()?->id;
        $today = Carbon::today()->toDateString();

        $existingLog = WirdLog::where('wird_id', $wird->id)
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
    }

    public function logProgress(Request $request, $id): JsonResponse
    {
        $wird = Wird::findOrFail($id);
        $validated = $request->validate([
            'from_page' => 'required|integer|min:1|max:604',
            'to_page' => 'required|integer|min:1|max:604',
            'reading_mode' => 'nullable|string|in:in_app,physical_mushaf',
            'notes' => 'nullable|string',
        ]);

        $userId = $request->user()?->id;
        $today = Carbon::today()->toDateString();
        $pagesRead = max(1, $validated['to_page'] - $validated['from_page'] + 1);
        $bonus = max(0, $pagesRead - $wird->target_units);

        // Record log
        $log = WirdLog::updateOrCreate(
            [
                'wird_id' => $wird->id,
                'log_date' => $today,
            ],
            [
                'user_id' => $userId,
                'from_page' => $validated['from_page'],
                'to_page' => $validated['to_page'],
                'actual_units' => $pagesRead,
                'bonus_units' => $bonus,
                'reading_mode' => $validated['reading_mode'] ?? 'in_app',
                'notes' => $validated['notes'] ?? null,
            ]
        );

        // Next time will start from to_page + 1
        $nextPage = min(604, $validated['to_page'] + 1);
        $wird->update([
            'current_page' => $nextPage,
            'pending_physical_pledge' => false,
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تقبل الله طاعتكم! تم تسجيل ورد اليوم بنجاح مبارك',
            'data' => [
                'wird' => $wird->fresh(),
                'log' => $log,
                'pages_read' => $pagesRead,
                'bonus_units' => $bonus,
                'next_start_page' => $nextPage,
            ],
            'is_completed_today' => true,
        ]);
    }

    public function setPendingPledge(Request $request, $id): JsonResponse
    {
        $wird = Wird::findOrFail($id);
        $validated = $request->validate([
            'pending' => 'required|boolean',
        ]);

        $wird->update([
            'pending_physical_pledge' => $validated['pending'],
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث حالة الورد',
            'data' => $wird,
        ]);
    }

    public function destroy($id): JsonResponse
    {
        $wird = Wird::find($id);
        if ($wird) {
            $wird->delete();
        }

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الورد بنجاح',
        ]);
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
        $title = $request->input('title', '');
        $type = $request->input('type');
        $scheduleType = $request->input('schedule_type', 'fixed_time');
        $fixedTime = $request->input('fixed_time');
        $offsetMinutes = intval($request->input('offset_minutes', 0));
        $userId = $request->user()?->id;

        // Fetch other active wirds for this user
        $otherWirds = Wird::when($userId, fn($q) => $q->where('user_id', $userId))
            ->where('is_active', true)
            ->when($currentWirdId, fn($q) => $q->where('id', '!=', $currentWirdId))
            ->get();

        $sleepWird = $otherWirds->first(fn($w) => $w->type === 'sleep' || str_contains($w->title, 'نوم') || str_contains($w->title, 'النوم'));
        $prayerTimes = $request->input('prayer_times');

        if ($scheduleType === 'fixed_time' && $fixedTime) {
            $wirdMinutes = $this->timeToMinutes($fixedTime);
            if ($wirdMinutes === null) return null;
            $wirdHour = intval(floor($wirdMinutes / 60));

            // Rule 1: أذكار الصباح والمساء
            if ((str_contains($title, 'صباح') || str_contains($title, 'الصباح')) && $wirdHour >= 12) {
                return "أذكار الصباح يكون وقتها في أول النهار (من الفجر حتى الضحى قبل أذان الظهر). يرجى اختيار موعد صباحي.";
            }
            if ((str_contains($title, 'مساء') || str_contains($title, 'المساء')) && ($wirdHour < 15 && $wirdHour >= 4)) {
                return "أذكار المساء يبدأ وقتها بعد صلاة العصر وحتى العشاء. يرجى اختيار موعد مسائي.";
            }

            // Rule 2: ورد النوم
            if ($type === 'sleep' || str_contains($title, 'نوم') || str_contains($title, 'النوم')) {
                // Cannot be before Isha if Isha time is known
                if ($prayerTimes && isset($prayerTimes['isha'])) {
                    $ishaMin = $this->timeToMinutes($prayerTimes['isha']);
                    if ($ishaMin && $wirdMinutes < $ishaMin) {
                        return "لا يمكن جعل ورد النوم قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲";
                    }
                } elseif ($wirdHour < 19 && $wirdHour >= 4) {
                    return "لا يمكن جعل ورد النوم في أوقات النهار قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲";
                }

                // Sleep must be the maximum limit of the day
                foreach ($otherWirds as $other) {
                    if ($other->schedule_type === 'fixed_time' && $other->fixed_time) {
                        $otherMin = $this->timeToMinutes($other->fixed_time);
                        if ($otherMin !== null && $otherMin > $wirdMinutes && $otherMin < 1440) {
                            return "يوجد أوراد أخرى مجدولة بعد موعد النوم المحدد («{$other->title}» الساعة {$other->fixed_time}). ورد النوم هو ختام اليوم، يرجى تعديل مواعيدها أولاً لتكون قبل موعد نومك.";
                        }
                    }
                }
            } else {
                // If this is NOT sleep, but a sleep wird exists: cannot schedule after sleep!
                if ($sleepWird && $sleepWird->fixed_time) {
                    $sleepMin = $this->timeToMinutes($sleepWird->fixed_time);
                    if ($sleepMin !== null && $wirdMinutes >= $sleepMin) {
                        return "لا يمكن إنشاء أو تعديل الورد ليكون بعد موعد ورد النوم المحدد («{$sleepWird->title}» الساعة {$sleepWird->fixed_time}). ورد النوم هو الحد الأقصى لليوم لتستيقظ لصلاة الفجر بنشاط 🌙";
                    }
                }
            }

            // Rule 3: التعارض مع أوقات الصلاة (ترك 15 دقيقة على الأقل)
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
                        if ($pMin !== null && abs($wirdMinutes - $pMin) < 15) {
                            $suggestedMin = ($pMin + 15) % 1440;
                            $sH = intval(floor($suggestedMin / 60));
                            $sM = $suggestedMin % 60;
                            $suggestedStr = sprintf("%02d:%02d", $sH, $sM);
                            return "يوجد تعارض مع موعد صلاة {$pArabic} (الساعة {$prayerTimes[$pKey]}). يجب ترك ربع ساعة على الأقل بعد الأذان لأداء الصلاة والسنن (الموعد المقترح: بعد {$suggestedStr}).";
                        }
                    }
                }
            }

            // Rule 4: التعارض مع ورد آخر في نفس الوقت
            foreach ($otherWirds as $other) {
                if ($other->schedule_type === 'fixed_time' && $other->fixed_time) {
                    $otherMin = $this->timeToMinutes($other->fixed_time);
                    if ($otherMin !== null && abs($wirdMinutes - $otherMin) < 15) {
                        return "يوجد تعارض في الموعد مع ورد «{$other->title}» المجدول في تمام الساعة {$other->fixed_time}. يرجى ترك فارق زمني ربع ساعة على الأقل بين الأوراد.";
                    }
                }
            }
        } elseif ($scheduleType === 'prayer_linked') {
            if ($offsetMinutes < 15) {
                return "عند ربط الورد بموعد الصلاة، يجب ترك 15 دقيقة على الأقل بعد الأذان للوضوء وأداء صلاة الفريضة وسننها 🕌";
            }
        }

        return null;
    }
}
