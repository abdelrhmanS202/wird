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

class AnalyticsController extends Controller
{
    public function dashboard(Request $request): JsonResponse
    {
        $user = $request->user();
        $now = $user->userToday();
        $todayStr = $now->toDateString();

        $thisMonthStart = $now->copy()->startOfMonth()->toDateString();
        $thisMonthEnd = $now->copy()->endOfMonth()->toDateString();
        $lastMonthStart = $now->copy()->subMonthNoOverflow()->startOfMonth()->toDateString();
        $lastMonthEnd = $now->copy()->subMonthNoOverflow()->endOfMonth()->toDateString();

        // Active wirds
        $activeWirds = $user->wirds()->where('is_active', true)->get();
        $wirdsTotal = $activeWirds->count();

        // Today's metrics
        $todayWirdLogs = WirdLog::where('user_id', $user->id)
            ->where('log_date', $todayStr)
            ->get();

        $todayCompletedIds = $todayWirdLogs->pluck('wird_id')->filter()->unique()->values()->all();
        $todayWirdsCompleted = count($todayCompletedIds);
        $todayPagesRead = (int) $todayWirdLogs->sum('actual_units');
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

        $todayProtectionEvents = ProtectionEvent::where('user_id', $user->id)
            ->where('event_date', $todayStr)
            ->count();

        $todayTasbih = DailyTasbihLog::where('user_id', $user->id)
            ->where('log_date', $todayStr)
            ->first();
        $todayTasbihCount = (int) ($todayTasbih?->count ?? 0);
        $todayTasbihTarget = (int) ($todayTasbih?->target_count ?? 500);

        $todayAudit = DailySpiritualAudit::where('user_id', $user->id)
            ->where('audit_date', $todayStr)
            ->first();
        $todayAuditScore = $this->auditScore($todayAudit);

        // Monthly metrics (this month vs last month)
        $thisMonthWirdLogs = WirdLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$thisMonthStart, $thisMonthEnd])
            ->get();
        $lastMonthWirdLogs = WirdLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$lastMonthStart, $lastMonthEnd])
            ->get();

        $thisMonthTasbih = DailyTasbihLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$thisMonthStart, $thisMonthEnd])
            ->get();
        $lastMonthTasbih = DailyTasbihLog::where('user_id', $user->id)
            ->whereBetween('log_date', [$lastMonthStart, $lastMonthEnd])
            ->get();

        $thisMonthAudits = DailySpiritualAudit::where('user_id', $user->id)
            ->whereBetween('audit_date', [$thisMonthStart, $thisMonthEnd])
            ->get();

        $pagesThisMonth = (int) $thisMonthWirdLogs->sum('actual_units');
        $pagesLastMonth = (int) $lastMonthWirdLogs->sum('actual_units');

        $completionsThisMonth = $thisMonthWirdLogs->count();
        $completionsLastMonth = $lastMonthWirdLogs->count();

        $tasbihThisMonth = (int) $thisMonthTasbih->sum('count');
        $tasbihLastMonth = (int) $lastMonthTasbih->sum('count');

        $activeDaysThisMonth = $thisMonthWirdLogs->pluck('log_date')
            ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d)
            ->merge(
                $thisMonthTasbih->where('count', '>', 0)
                    ->pluck('log_date')
                    ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d)
            )
            ->unique()
            ->count();

        $activeDaysLastMonth = $lastMonthWirdLogs->pluck('log_date')
            ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d)
            ->merge(
                $lastMonthTasbih->where('count', '>', 0)
                    ->pluck('log_date')
                    ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d)
            )
            ->unique()
            ->count();

        // Monthly daily breakdown for report
        $wirdsByDate = $thisMonthWirdLogs->groupBy(
            fn ($item) => $item->log_date instanceof Carbon ? $item->log_date->toDateString() : (string) $item->log_date
        );
        $tasbihByDate = $thisMonthTasbih->keyBy(
            fn ($item) => $item->log_date instanceof Carbon ? $item->log_date->toDateString() : (string) $item->log_date
        );
        $auditsByDate = $thisMonthAudits->keyBy(
            fn ($item) => $item->audit_date instanceof Carbon ? $item->audit_date->toDateString() : (string) $item->audit_date
        );

        $allDates = $wirdsByDate->keys()
            ->merge($tasbihByDate->keys())
            ->merge($auditsByDate->keys())
            ->unique()
            ->sortDesc()
            ->values();

        $dailyBreakdown = $allDates->map(function (string $dateStr) use ($wirdsByDate, $tasbihByDate, $auditsByDate) {
            $dayLogs = $wirdsByDate->get($dateStr, collect());
            $dayTasbih = $tasbihByDate->get($dateStr);
            $dayAudit = $auditsByDate->get($dateStr);
            $tCount = (int) ($dayTasbih?->count ?? 0);
            $tTarget = (int) ($dayTasbih?->target_count ?? 500);

            return [
                'date' => $dateStr,
                'pages_read' => (int) $dayLogs->sum('actual_units'),
                'wirds_completed' => $dayLogs->pluck('wird_id')->filter()->unique()->count(),
                'tasbih_count' => $tCount,
                'tasbih_goal_met' => $tCount >= $tTarget,
                'audit_score' => $this->auditScore($dayAudit),
            ];
        })->values();

        // Calculate streak (up to 60 days back)
        $streakDays = $this->calculateStreak($user->id, $now);

        // Rolling 30-day report & analysis (including protection/search events)
        $thirtyDayReport = $this->buildThirtyDayReport($user->id, $now, $activeWirds);

        return response()->json([
            'status' => true,
            'data' => [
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
            ],
        ]);
    }

    private function buildThirtyDayReport(int $userId, Carbon $now, $activeWirds): array
    {
        $start = $now->copy()->subDays(29);
        $startStr = $start->toDateString();
        $endStr = $now->toDateString();
        $wirdsTotal = $activeWirds->count();

        $wirdLogs = WirdLog::where('user_id', $userId)
            ->whereBetween('log_date', [$startStr, $endStr])
            ->get()
            ->groupBy(fn ($item) => $item->log_date instanceof Carbon ? $item->log_date->toDateString() : (string) $item->log_date);

        $tasbihLogs = DailyTasbihLog::where('user_id', $userId)
            ->whereBetween('log_date', [$startStr, $endStr])
            ->get()
            ->keyBy(fn ($item) => $item->log_date instanceof Carbon ? $item->log_date->toDateString() : (string) $item->log_date);

        $audits = DailySpiritualAudit::where('user_id', $userId)
            ->whereBetween('audit_date', [$startStr, $endStr])
            ->get()
            ->keyBy(fn ($item) => $item->audit_date instanceof Carbon ? $item->audit_date->toDateString() : (string) $item->audit_date);

        $protectionEvents = ProtectionEvent::where('user_id', $userId)
            ->whereBetween('event_date', [$startStr, $endStr])
            ->get()
            ->groupBy(fn ($item) => $item->event_date instanceof Carbon ? $item->event_date->toDateString() : (string) $item->event_date);

        $days = [];
        $goalMetDays = 0;
        $partialDays = 0;
        $warningDays = 0;
        $missedDays = 0;
        $totalProtectionEvents = 0;
        $totalPages30d = 0;
        $totalTasbih30d = 0;

        for ($i = 0; $i < 30; $i++) {
            $dateStr = $start->copy()->addDays($i)->toDateString();
            $dayLogs = $wirdLogs->get($dateStr, collect());
            $dayTasbih = $tasbihLogs->get($dateStr);
            $dayAudit = $audits->get($dateStr);
            $dayEvents = $protectionEvents->get($dateStr, collect());

            $completedIds = $dayLogs->pluck('wird_id')->filter()->unique()->values()->all();
            $wirdsCompleted = count($completedIds);
            $pagesRead = (int) $dayLogs->sum('actual_units');
            $tCount = (int) ($dayTasbih?->count ?? 0);
            $tTarget = (int) ($dayTasbih?->target_count ?? 500);
            $tGoalMet = $tCount >= $tTarget;
            $auditScore = $this->auditScore($dayAudit);

            $eventsCount = $dayEvents->count();
            $targets = $dayEvents->pluck('target')->filter()->unique()->values()->all();

            $completedTitles = $activeWirds
                ->filter(fn ($w) => in_array($w->id, $completedIds))
                ->pluck('title')
                ->values()
                ->all();
            $missedTitles = $activeWirds
                ->filter(fn ($w) => !in_array($w->id, $completedIds))
                ->pluck('title')
                ->values()
                ->all();

            if ($eventsCount > 0) {
                $status = 'temptation_warning';
                $warningDays++;
            } elseif (($wirdsTotal > 0 && $wirdsCompleted >= $wirdsTotal) || ($wirdsTotal === 0 && ($pagesRead > 0 || $tGoalMet))) {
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
                'wirds_total' => $wirdsTotal,
                'wirds_completed' => $wirdsCompleted,
                'completed_wird_titles' => $completedTitles,
                'missed_wird_titles' => $missedTitles,
                'pages_read' => $pagesRead,
                'tasbih_count' => $tCount,
                'tasbih_goal_met' => $tGoalMet,
                'audit_score' => $auditScore,
                'protection_events_count' => $eventsCount,
                'protection_targets' => $targets,
            ];
        }

        $wirdGoalPercent = (int) round(($goalMetDays / 30) * 100);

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
            + (int) $audit->wird_completed
            + (int) $audit->dhikr_completed
            + (int) $audit->gaze_completed
            + (int) $audit->witr_completed;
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
        $since = $today->copy()->subDays(60)->toDateString();

        $wirdDates = WirdLog::where('user_id', $userId)
            ->where('log_date', '>=', $since)
            ->pluck('log_date')
            ->map(fn ($d) => $d instanceof Carbon ? $d->toDateString() : (string) $d);

        $tasbihDates = DailyTasbihLog::where('user_id', $userId)
            ->where('log_date', '>=', $since)
            ->where('count', '>=', 33)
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
