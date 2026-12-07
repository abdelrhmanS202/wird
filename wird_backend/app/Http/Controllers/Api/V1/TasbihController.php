<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailySpiritualAudit;
use App\Models\DailyTasbihLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TasbihController extends Controller
{
    public function today(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        $log = DailyTasbihLog::firstOrCreate(
            [
                'user_id' => $user->id,
                'log_date' => $today,
            ],
            [
                'count' => 0,
                'target_count' => 500,
                'source' => 'app',
                'milestone_500_reached' => false,
            ]
        );

        return response()->json([
            'status' => true,
            'data' => [
                'log_date' => $today,
                'count' => (int) $log->count,
                'target_count' => (int) $log->target_count,
                'source' => $log->source,
                'milestone_500_reached' => (bool) $log->milestone_500_reached,
            ],
        ]);
    }

    public function sync(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'log_date' => 'nullable|date',
            'count' => 'required|integer|min:0|max:1000000',
            'target_count' => 'nullable|integer|min:1|max:100000',
            'source' => 'nullable|string|max:30',
            'mode' => 'nullable|string|in:max,set',
        ]);

        $logDate = $validated['log_date'] ?? $user->userDateString();
        $mode = $validated['mode'] ?? 'max';
        $incomingCount = (int) $validated['count'];

        $log = DailyTasbihLog::firstOrNew([
            'user_id' => $user->id,
            'log_date' => $logDate,
        ]);

        $newCount = $mode === 'set'
            ? $incomingCount
            : max((int) ($log->count ?? 0), $incomingCount);

        $targetCount = $validated['target_count'] ?? ($log->target_count ?: 500);

        $log->count = $newCount;
        $log->target_count = $targetCount;
        $log->source = $validated['source'] ?? ($log->source ?: 'app');
        $log->milestone_500_reached = $log->milestone_500_reached || ($newCount >= $targetCount);
        $log->save();

        if ($newCount >= 33) {
            DailySpiritualAudit::updateOrCreate(
                [
                    'user_id' => $user->id,
                    'audit_date' => $logDate,
                ],
                [
                    'dhikr_completed' => true,
                ]
            );
        }

        return response()->json([
            'status' => true,
            'message' => 'تمت مزامنة التسبيح بنجاح',
            'data' => [
                'log_date' => $logDate,
                'count' => (int) $log->count,
                'target_count' => (int) $log->target_count,
                'source' => $log->source,
                'milestone_500_reached' => (bool) $log->milestone_500_reached,
            ],
        ]);
    }
}
