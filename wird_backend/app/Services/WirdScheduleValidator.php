<?php

namespace App\Services;

use App\Models\User;
use App\Models\Wird;
use Illuminate\Http\Request;

class WirdScheduleValidator
{
    /**
     * Circular difference in minutes on a 24-hour clock (0 to 1440).
     * Correctly handles circular midnight transitions (e.g. 23:55 to 00:05 is 10 minutes).
     */
    public function circularMinuteDiff(int $m1, int $m2): int
    {
        $diff = abs($m1 - $m2);
        return min($diff, 1440 - $diff);
    }

    public function timeToMinutes(?string $timeStr): ?int
    {
        if (!$timeStr) {
            return null;
        }
        $parts = explode(':', $timeStr);
        if (count($parts) < 2) {
            return null;
        }
        return intval($parts[0]) * 60 + intval($parts[1]);
    }

    public function schedulesOverlapDays(?string $freqA, ?array $daysA, ?string $freqB, ?array $daysB): bool
    {
        $specificA = in_array($freqA, ['weekly', 'custom_days'], true) && !empty($daysA);
        $specificB = in_array($freqB, ['weekly', 'custom_days'], true) && !empty($daysB);
        if (!$specificA || !$specificB) {
            return true;
        }
        return !empty(array_intersect($daysA, $daysB));
    }

    public function validate(Request $request, User $user, ?Wird $existingWird = null): ?string
    {
        $currentWirdId = $existingWird?->id;
        $scheduleType = $request->input('schedule_type') ?? ($existingWird?->schedule_type ?? 'fixed_time');
        $fixedTime = $request->input('fixed_time') ?? $existingWird?->fixed_time;
        $offsetMinutes = intval($request->input('offset_minutes', $existingWird?->offset_minutes ?? 0));
        $frequency = $request->input('frequency') ?? ($existingWird?->frequency ?? 'daily');
        $selectedDays = $request->input('selected_days') ?? $existingWird?->selected_days;

        if ($scheduleType === 'prayer_linked') {
            if ($offsetMinutes < 0) {
                return "يجب أن يكون وقت الورد بعد الأذان أو محدداً بدقة 🕌";
            }
            return null;
        }

        if ($scheduleType === 'fixed_time' && $fixedTime) {
            $wirdMinutes = $this->timeToMinutes($fixedTime);
            if ($wirdMinutes === null) {
                return null;
            }

            $otherWirds = $user->wirds()
                ->where('is_active', true)
                ->when($currentWirdId, fn ($q) => $q->where('id', '!=', $currentWirdId))
                ->get();

            foreach ($otherWirds as $other) {
                if ($other->schedule_type === 'fixed_time' && $other->fixed_time) {
                    if (!$this->schedulesOverlapDays($frequency, $selectedDays, $other->frequency, $other->selected_days)) {
                        continue;
                    }
                    $otherMin = $this->timeToMinutes($other->fixed_time);
                    if ($otherMin !== null && $this->circularMinuteDiff($wirdMinutes, $otherMin) < 15) {
                        return "يوجد تعارض في الموعد مع ورد «{$other->title}» المجدول في تمام الساعة {$other->fixed_time}. يرجى ترك فارق زمني ربع ساعة على الأقل بين الأوراد.";
                    }
                }
            }

            $prayerTimes = $request->input('prayer_times');
            if ($prayerTimes && is_array($prayerTimes)) {
                $prayerNamesArabic = [
                    'fajr' => 'الفجر',
                    'dhuhr' => 'الظهر',
                    'asr' => 'العصر',
                    'maghrib' => 'المغرب',
                    'isha' => 'العشاء',
                ];
                foreach ($prayerNamesArabic as $pKey => $pArabic) {
                    if (isset($prayerTimes[$pKey])) {
                        $pMin = $this->timeToMinutes($prayerTimes[$pKey]);
                        if ($pMin !== null && $this->circularMinuteDiff($wirdMinutes, $pMin) < 15) {
                            $suggestedMin = ($pMin + 15) % 1440;
                            $sH = intval(floor($suggestedMin / 60));
                            $sM = $suggestedMin % 60;
                            $suggestedStr = sprintf('%02d:%02d', $sH, $sM);
                            return "يوجد تعارض مع موعد صلاة {$pArabic} (الساعة {$prayerTimes[$pKey]}). يجب ترك ربع ساعة على الأقل بعد الأذان لأداء الصلاة والسنن (الموعد المقترح: بعد {$suggestedStr}).";
                        }
                    }
                }
            }
        }

        return null;
    }
}
