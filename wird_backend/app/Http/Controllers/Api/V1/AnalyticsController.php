<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailySpiritualAudit;
use App\Models\DailyTasbihLog;
use App\Models\ProtectionEvent;
use App\Models\WirdLog;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class AnalyticsController extends Controller
{
    public static function forgetUserCache(int $userId): void
    {
        $key = "analytics:ver:{$userId}";
        Cache::add($key, 0, now()->addDays(30));
        Cache::increment($key);
    }

    public function dashboard(Request $request): JsonResponse
    {
        $user = $request->user();
        $now = $user->userToday();
        $todayStr = $now->toDateString();
        $version = (int) Cache::get("analytics:ver:{$user->id}", 0);
        $cacheKey = "analytics:dashboard:u:{$user->id}:{$todayStr}:v{$version}";

        $payload = Cache::remember($cacheKey, now()->addSeconds(60), function () use ($user, $now, $todayStr) {
            return $this->buildDashboardPayload($user, $now, $todayStr);
        });

        return response()->json([
            'status' => true,
            'data' => $payload,
        ]);
    }

    private function buildDashboardPayload($user, Carbon $now, string $todayStr): array
    {
        $tz = $user->timezone ?: 'Africa/Cairo';
        $thisMonthStart = $now->copy()->startOfMonth()->toDateString();
        $thisMonthEnd = $now->copy()->endOfMonth()->toDateString();
        $lastMonthStart = $now->copy()->subMonthNoOverflow()->startOfMonth()->toDateString();
        $lastMonthEnd = $now->copy()->subMonthNoOverflow()->endOfMonth()->toDateString();
        $thirtyDayStart = $now->copy()->subDays(29)->toDateString();

        $rangeStart = min($lastMonthStart, $thirtyDayStart);
        $rangeEnd = max($thisMonthEnd, $todayStr);

        // Single consolidated fetch per table across the entire dashboard window
        $activeWirds = $user->wirds()->where('is_active', true)->get();
        $wirdsTotal = $activeWirds->count();
        $activeWirdIds = $activeWirds->pluck('id')->all();

        // Map all user wird types (including soft-deleted/inactive) so pages_read only counts page-based wirds
        $pageWirdIds = $user->wirds()
            ->withTrashed()
            ->whereIn('type', ['quran', 'reading'])
            ->pluck('id')
            ->flip();

        $allWirdLogs = WirdLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$rangeStart, $rangeEnd])
            ->get();

        $allTasbihLogs = DailyTasbihLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$rangeStart, $rangeEnd])
            ->get();

        $allAudits = DailySpiritualAudit::where('user_id', $user->id)
            ->whereBetween('audit_date', [$rangeStart, $rangeEnd])
            ->get();

        $thirtyDayProtectionEvents = ProtectionEvent::where('user_id', $user->id)
            ->whereBetween('event_date', [$thirtyDayStart, $todayStr])
            ->get(['event_date', 'target']);

        $normalizeDate = static fn ($d): string => $d instanceof Carbon ? $d->toDateString() : (string) $d;
        $sumPages = static fn ($logs): int => (int) $logs
            ->filter(fn ($l) => $l->khatmah_id !== null || ($l->wird_id !== null && $pageWirdIds->has($l->wird_id)))
            ->sum('actual_units');

        // Today's metrics (derived from consolidated collections)
        $todayWirdLogs = $allWirdLogs->filter(fn ($l) => $normalizeDate($l->log_date) === $todayStr);
        $todayCompletedIdsRaw = $todayWirdLogs->pluck('wird_id')->filter()->unique()->values()->all();
        // Intersect with active wirds so deleted/archived wirds never make wirds_completed > wirds_total
        $todayCompletedIds = array_values(array_intersect($todayCompletedIdsRaw, $activeWirdIds));
        $todayWirdsCompleted = count($todayCompletedIds);
        $todayPagesRead = $sumPages($todayWirdLogs);
        $todayWirdsPercent = $wirdsTotal > 0
            ? (int) min(100, round(($todayWirdsCompleted / $wirdsTotal) * 100))
            : 0;

        $todayCompletedWirdsList = $activeWirds
            ->filter(fn ($w) => in_array($w->id, $todayCompletedIds))
            ->map(fn ($w) => ['id' => $w->id, 'title' => $w->title, 'type' => $w->type])
            ->values();
        $todayPendingWirdsList = $activeWirds
            ->filter(fn ($w) => !in_array($w->id, $todayCompletedIds))
            ->map(fn ($w) => ['id' => $w->id, 'title' => $w->title, 'type' => $w->type])
            ->values();

        $todayProtectionEvents = $thirtyDayProtectionEvents
            ->filter(fn ($e) => $normalizeDate($e->event_date) === $todayStr)
            ->count();

        $todayTasbih = $allTasbihLogs->first(fn ($t) => $normalizeDate($t->log_date) === $todayStr);
        $todayTasbihCount = (int) ($todayTasbih?->count ?? 0);
        $todayTasbihTarget = (int) ($todayTasbih?->target_count ?? 500);

        $todayAudit = $allAudits->first(fn ($a) => $normalizeDate($a->audit_date) === $todayStr);
        $todayAuditScore = $this->auditScore($todayAudit);

        // Monthly metrics (this month vs last month)
        $thisMonthWirdLogs = $allWirdLogs->filter(function ($l) use ($normalizeDate, $thisMonthStart, $thisMonthEnd) {
            $d = $normalizeDate($l->log_date);
            return $d >= $thisMonthStart && $d <= $thisMonthEnd;
        });
        $lastMonthWirdLogs = $allWirdLogs->filter(function ($l) use ($normalizeDate, $lastMonthStart, $lastMonthEnd) {
            $d = $normalizeDate($l->log_date);
            return $d >= $lastMonthStart && $d <= $lastMonthEnd;
        });

        $thisMonthTasbih = $allTasbihLogs->filter(function ($t) use ($normalizeDate, $thisMonthStart, $thisMonthEnd) {
            $d = $normalizeDate($t->log_date);
            return $d >= $thisMonthStart && $d <= $thisMonthEnd;
        });
        $lastMonthTasbih = $allTasbihLogs->filter(function ($t) use ($normalizeDate, $lastMonthStart, $lastMonthEnd) {
            $d = $normalizeDate($t->log_date);
            return $d >= $lastMonthStart && $d <= $lastMonthEnd;
        });

        $thisMonthAudits = $allAudits->filter(function ($a) use ($normalizeDate, $thisMonthStart, $thisMonthEnd) {
            $d = $normalizeDate($a->audit_date);
            return $d >= $thisMonthStart && $d <= $thisMonthEnd;
        });

        $pagesThisMonth = $sumPages($thisMonthWirdLogs);
        $pagesLastMonth = $sumPages($lastMonthWirdLogs);

        $completionsThisMonth = $thisMonthWirdLogs->count();
        $completionsLastMonth = $lastMonthWirdLogs->count();

        $tasbihThisMonth = (int) $thisMonthTasbih->sum('count');
        $tasbihLastMonth = (int) $lastMonthTasbih->sum('count');

        $activeDaysThisMonth = $thisMonthWirdLogs->pluck('log_date')
            ->map($normalizeDate)
            ->merge(
                $thisMonthTasbih->where('count', '>=', 33)
                    ->pluck('log_date')
                    ->map($normalizeDate)
            )
            ->unique()
            ->count();

        $activeDaysLastMonth = $lastMonthWirdLogs->pluck('log_date')
            ->map($normalizeDate)
            ->merge(
                $lastMonthTasbih->where('count', '>=', 33)
                    ->pluck('log_date')
                    ->map($normalizeDate)
            )
            ->unique()
            ->count();

        // Monthly daily breakdown for report
        $wirdsByDate = $thisMonthWirdLogs->groupBy(fn ($item) => $normalizeDate($item->log_date));
        $tasbihByDate = $thisMonthTasbih->keyBy(fn ($item) => $normalizeDate($item->log_date));
        $auditsByDate = $thisMonthAudits->keyBy(fn ($item) => $normalizeDate($item->audit_date));

        $allDates = $wirdsByDate->keys()
            ->merge($tasbihByDate->keys())
            ->merge($auditsByDate->keys())
            ->unique()
            ->sortDesc()
            ->values();

        $dailyBreakdown = $allDates->map(function (string $dateStr) use ($wirdsByDate, $tasbihByDate, $auditsByDate, $activeWirdIds, $sumPages) {
            $dayLogs = $wirdsByDate->get($dateStr, collect());
            $dayTasbih = $tasbihByDate->get($dateStr);
            $dayAudit = $auditsByDate->get($dateStr);
            $tCount = (int) ($dayTasbih?->count ?? 0);
            $tTarget = (int) ($dayTasbih?->target_count ?? 500);
            $dayCompletedIds = array_values(array_intersect(
                $dayLogs->pluck('wird_id')->filter()->unique()->values()->all(),
                $activeWirdIds
            ));

            return [
                'date' => $dateStr,
                'pages_read' => $sumPages($dayLogs),
                'wirds_completed' => count($dayCompletedIds),
                'tasbih_count' => $tCount,
                'tasbih_goal_met' => $tCount >= $tTarget,
                'audit_score' => $this->auditScore($dayAudit),
                'audit_max_score' => 9,
            ];
        })->values();

        // Calculate full unbounded streak across user's history
        $streakDays = $this->calculateStreak($user->id, $now);

        // Rolling 30-day report & analysis built from already-loaded collections (0 extra queries)
        $thirtyDayReport = $this->buildThirtyDayReport(
            $now,
            $tz,
            $activeWirds,
            $allWirdLogs,
            $allTasbihLogs,
            $allAudits,
            $thirtyDayProtectionEvents,
            $sumPages
        );

        return [
            'today' => [
                'date' => $todayStr,
                'wirds_total' => $wirdsTotal,
                'wirds_completed' => $todayWirdsCompleted,
                'wirds_percent' => $todayWirdsPercent,
                'completed_wirds' => $todayCompletedWirdsList,
                'pending_wirds' => $todayPendingWirdsList,
                'protection_events_count' => $todayProtectionEvents,
                'pages_read' => $todayPagesRead,
                'tasbih_count' => $todayTasbihCount,
                'tasbih_target' => $todayTasbihTarget,
                'tasbih_milestone_reached' => $todayTasbihCount >= $todayTasbihTarget,
                'audit_score' => $todayAuditScore,
                'audit_max_score' => 9,
                'sabah_adhkar_completed' => (bool) ($todayAudit?->sabah_adhkar_completed ?? false),
                'masaa_adhkar_completed' => (bool) ($todayAudit?->masaa_adhkar_completed ?? false),
                'adhkar_points' => (int) ($todayAudit?->sabah_adhkar_completed ?? false)
                    + (int) ($todayAudit?->masaa_adhkar_completed ?? false),
            ],
            'monthly' => [
                'month_label' => $now->format('Y-m'),
                'pages_read' => $pagesThisMonth,
                'pages_last_month' => $pagesLastMonth,
                'pages_trend' => $this->computeTrend($pagesThisMonth, $pagesLastMonth),
                'wirds_completions' => $completionsThisMonth,
                'wirds_last_month' => $completionsLastMonth,
                'wirds_trend' => $this->computeTrend($completionsThisMonth, $completionsLastMonth),
                'tasbih_total' => $tasbihThisMonth,
                'tasbih_last_month' => $tasbihLastMonth,
                'tasbih_trend' => $this->computeTrend($tasbihThisMonth, $tasbihLastMonth),
                'active_days' => $activeDaysThisMonth,
                'active_days_last_month' => $activeDaysLastMonth,
                'active_days_trend' => $this->computeTrend($activeDaysThisMonth, $activeDaysLastMonth),
                'days_tasbih_goal_met' => $thisMonthTasbih->filter(fn ($t) => $t->count >= ($t->target_count ?: 500))->count(),
            ],
            'streak_days' => $streakDays,
            'daily_breakdown' => $dailyBreakdown,
            'thirty_day_report' => $thirtyDayReport,
        ];
    }

    private function buildThirtyDayReport(
        Carbon $now,
        string $tz,
        $activeWirds,
        $allWirdLogs,
        $allTasbihLogs,
        $allAudits,
        $thirtyDayProtectionEvents,
        callable $sumPages
    ): array {
        $start = $now->copy()->subDays(29);
        $startStr = $start->toDateString();
        $endStr = $now->toDateString();
        $normalizeDate = static fn ($d): string => $d instanceof Carbon ? $d->toDateString() : (string) $d;

        $wirdLogs = $allWirdLogs
            ->filter(function ($item) use ($normalizeDate, $startStr, $endStr) {
                $d = $normalizeDate($item->log_date);
                return $d >= $startStr && $d <= $endStr;
            })
            ->groupBy(fn ($item) => $normalizeDate($item->log_date));

        $tasbihLogs = $allTasbihLogs
            ->filter(function ($item) use ($normalizeDate, $startStr, $endStr) {
                $d = $normalizeDate($item->log_date);
                return $d >= $startStr && $d <= $endStr;
            })
            ->keyBy(fn ($item) => $normalizeDate($item->log_date));

        $audits = $allAudits
            ->filter(function ($item) use ($normalizeDate, $startStr, $endStr) {
                $d = $normalizeDate($item->audit_date);
                return $d >= $startStr && $d <= $endStr;
            })
            ->keyBy(fn ($item) => $normalizeDate($item->audit_date));

        $protectionEvents = $thirtyDayProtectionEvents
            ->groupBy(fn ($item) => $normalizeDate($item->event_date));

        $days = [];
        $goalMetDays = 0;
        $partialDays = 0;
        $warningDays = 0;
        $missedDays = 0;
        $wirdGoalAchievedDays = 0;
        $totalProtectionEvents = 0;
        $totalPages30d = 0;
        $totalTasbih30d = 0;

        for ($i = 0; $i < 30; $i++) {
            $dayCarbon = $start->copy()->addDays($i);
            $dateStr = $dayCarbon->toDateString();
            $dayOfWeek = $dayCarbon->dayOfWeek; // 0=Sun..6=Sat
            $dayLogs = $wirdLogs->get($dateStr, collect());
            $dayTasbih = $tasbihLogs->get($dateStr);
            $dayAudit = $audits->get($dateStr);
            $dayEvents = $protectionEvents->get($dateStr, collect());

            $completedIdsRaw = $dayLogs->pluck('wird_id')->filter()->unique()->values()->all();

            // Do not retroactively penalize past days for wirds created after that day or not scheduled on that day
            $dayActiveWirds = $activeWirds->filter(function ($w) use ($dateStr, $tz, $completedIdsRaw, $dayOfWeek) {
                if (in_array($w->id, $completedIdsRaw, true)) {
                    return true;
                }
                if ($w->created_at && $w->created_at->copy()->setTimezone($tz)->toDateString() > $dateStr) {
                    return false;
                }
                if (in_array($w->frequency, ['weekly', 'custom_days'], true) && is_array($w->selected_days) && !empty($w->selected_days)) {
                    return in_array($dayOfWeek, array_map('intval', $w->selected_days), true);
                }
                return true;
            });
            $dayWirdsTotal = $dayActiveWirds->count();
            $dayActiveWirdIds = $dayActiveWirds->pluck('id')->all();

            $completedIds = array_values(array_intersect($completedIdsRaw, $dayActiveWirdIds));
            $wirdsCompleted = count($completedIds);
            $pagesRead = $sumPages($dayLogs);
            $tCount = (int) ($dayTasbih?->count ?? 0);
            $tTarget = (int) ($dayTasbih?->target_count ?? 500);
            $tGoalMet = $tCount >= $tTarget;
            $auditScore = $this->auditScore($dayAudit);

            $eventsCount = $dayEvents->count();
            $targets = $dayEvents->pluck('target')->filter()->unique()->values()->all();

            $completedTitles = $dayActiveWirds
                ->filter(fn ($w) => in_array($w->id, $completedIds))
                ->pluck('title')
                ->values()
                ->all();
            $missedTitles = $dayActiveWirds
                ->filter(fn ($w) => !in_array($w->id, $completedIds))
                ->pluck('title')
                ->values()
                ->all();

            $metWirdGoal = ($dayWirdsTotal > 0 && $wirdsCompleted >= $dayWirdsTotal)
                || ($dayWirdsTotal === 0 && ($pagesRead > 0 || $tGoalMet));
            $hasWarning = $eventsCount > 0;

            if ($metWirdGoal) {
                $wirdGoalAchievedDays++;
            }

            if ($hasWarning) {
                $status = 'temptation_warning';
                $warningDays++;
            } elseif ($metWirdGoal) {
                $status = 'goal_met';
                $goalMetDays++;
            } elseif ($wirdsCompleted > 0 || $pagesRead > 0 || $tCount > 0 || $auditScore > 0) {
                $status = 'partial';
                $partialDays++;
            } else {
                $status = 'missed';
                $missedDays++;
            }

            $totalProtectionEvents += $eventsCount;
            $totalPages30d += $pagesRead;
            $totalTasbih30d += $tCount;

            $days[] = [
                'date' => $dateStr,
                'status' => $status,
                'has_temptation_warning' => $hasWarning,
                'wirds_total' => $dayWirdsTotal,
                'wirds_completed' => $wirdsCompleted,
                'completed_wird_titles' => $completedTitles,
                'missed_wird_titles' => $missedTitles,
                'pages_read' => $pagesRead,
                'tasbih_count' => $tCount,
                'tasbih_goal_met' => $tGoalMet,
                'audit_score' => $auditScore,
                'audit_max_score' => 9,
                'protection_events_count' => $eventsCount,
                'protection_targets' => $targets,
            ];
        }

        $wirdGoalPercent = (int) round(($wirdGoalAchievedDays / 30) * 100);

        return [
            'start_date' => $startStr,
            'end_date' => $endStr,
            'days' => $days,
            'analysis' => [
                'total_days' => 30,
                'goal_met_days' => $goalMetDays,
                'partial_days' => $partialDays,
                'warning_days' => $warningDays,
                'missed_days' => $missedDays,
                'total_protection_events' => $totalProtectionEvents,
                'wird_goal_achievement_percent' => $wirdGoalPercent,
                'reached_30_day_goal' => $wirdGoalPercent >= 80,
                'total_pages_30d' => $totalPages30d,
                'total_tasbih_30d' => $totalTasbih30d,
            ],
        ];
    }

    private function auditScore(?DailySpiritualAudit $audit): int
    {
        if (!$audit) {
            return 0;
        }
        return (int) $audit->prayers_completed
            + (int) $audit->sunnah_completed
            + (int) $audit->wird_completed
            + (int) $audit->dhikr_completed
            + (int) $audit->gaze_completed
            + (int) $audit->charity_completed
            + (int) $audit->family_completed
            + (int) $audit->witr_completed
            + (int) $audit->forgiveness_completed;
    }

    private function computeTrend(int $current, int $previous): array
    {
        if ($previous === 0) {
            return [
                'direction' => $current > 0 ? 'up' : 'same',
                'delta_percent' => $current > 0 ? 100 : 0,
            ];
        }

        $delta = (int) round((($current - $previous) / $previous) * 100);
        return [
            'direction' => $delta > 0 ? 'up' : ($delta < 0 ? 'down' : 'same'),
            'delta_percent' => $delta,
        ];
    }

    private function calculateStreak(int $userId, Carbon $today): int
    {
        $todayStr = $today->toDateString();

        $wirdDates = WirdLog::where('user_id', $userId)
            ->where('log_date', '<=', $todayStr)
            ->distinct()
            ->pluck('log_date')
            ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d);

        $tasbihDates = DailyTasbihLog::where('user_id', $userId)
            ->where('log_date', '<=', $todayStr)
            ->where('count', '>=', 33)
            ->distinct()
            ->pluck('log_date')
            ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d);

        $activeSet = $wirdDates->merge($tasbihDates)->flip();

        $streak = 0;
        $cursor = $today->copy();
        // If today has no activity yet, allow streak starting from yesterday
        if (!$activeSet->has($cursor->toDateString())) {
            $cursor->subDay();
        }

        while ($activeSet->has($cursor->toDateString())) {
            $streak++;
            $cursor->subDay();
        }

        return $streak;
    }
}
