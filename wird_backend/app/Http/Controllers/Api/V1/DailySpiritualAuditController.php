<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\DailySpiritualAuditResource;
use App\Models\DailySpiritualAudit;
use App\Models\WirdLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DailySpiritualAuditController extends Controller
{
    /**
     * Get or initialize today's spiritual audit (محاسبة النفس).
     * Automatically links with today's completed Quran wirds or khatmahs in DB.
     */
    public function today(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        $audit = DailySpiritualAudit::firstOrCreate(
            [
                'user_id' => $user->id,
                'audit_date' => $today,
            ],
            [
                'prayers_completed' => false,
                'wird_completed' => false,
                'dhikr_completed' => false,
                'gaze_completed' => false,
                'witr_completed' => false,
                'wird_completion_source' => null,
            ]
        );

        // Smart sync: check if user already completed Quran wird or Khatmah today in DB
        if (!$audit->wird_completed) {
            $hasWirdLog = WirdLog::where('user_id', $user->id)
                ->where('log_date', $today)
                ->exists();

            if ($hasWirdLog) {
                $audit->update([
                    'wird_completed' => true,
                    'wird_completion_source' => $audit->wird_completion_source ?? 'daily_wird',
                ]);
            }
        }

        return response()->json([
            'status' => true,
            'message' => 'تم استرجاع محاسبة النفس لليوم بنجاح',
            'data' => new DailySpiritualAuditResource($audit->fresh()),
        ]);
    }

    /**
     * Toggle or update a specific question in today's spiritual audit.
     */
    public function toggleQuestion(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        $validated = $request->validate([
            'question_id' => 'required|string|in:prayers,wird,dhikr,sabah_adhkar,masaa_adhkar,gaze,witr',
            'status' => 'nullable|boolean',
            'date' => 'nullable|date',
            'source' => 'nullable|string|max:50',
            'notes' => 'nullable|string|max:500',
        ]);

        $auditDate = $validated['date'] ?? $today;
        $column = $validated['question_id'] . '_completed';

        $audit = DailySpiritualAudit::firstOrCreate(
            [
                'user_id' => $user->id,
                'audit_date' => $auditDate,
            ],
            [
                'prayers_completed' => false,
                'wird_completed' => false,
                'dhikr_completed' => false,
                'sabah_adhkar_completed' => false,
                'masaa_adhkar_completed' => false,
                'gaze_completed' => false,
                'witr_completed' => false,
            ]
        );

        $newVal = isset($validated['status'])
            ? (bool) $validated['status']
            : !$audit->{$column};

        $updateData = [$column => $newVal];
        if (in_array($validated['question_id'], ['sabah_adhkar', 'masaa_adhkar'], true) && $newVal) {
            $updateData['dhikr_completed'] = true;
        }
        if ($validated['question_id'] === 'wird' && !empty($validated['source'])) {
            $updateData['wird_completion_source'] = $validated['source'];
        }
        if (isset($validated['notes'])) {
            $updateData['notes'] = $validated['notes'];
        }

        $audit->update($updateData);

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث بند المحاسبة بنجاح',
            'data' => new DailySpiritualAuditResource($audit->fresh()),
        ]);
    }

    /**
     * Paginated history of past spiritual audits.
     */
    public function history(Request $request): JsonResponse
    {
        $user = $request->user();
        $limit = min(60, max(1, (int) $request->input('limit', 15)));

        $audits = DailySpiritualAudit::where('user_id', $user->id)
            ->orderBy('audit_date', 'desc')
            ->paginate($limit);

        return response()->json([
            'status' => true,
            'data' => DailySpiritualAuditResource::collection($audits->items()),
            'pagination' => [
                'current_page' => $audits->currentPage(),
                'last_page' => $audits->lastPage(),
                'total' => $audits->total(),
                'per_page' => $audits->perPage(),
            ],
        ]);
    }
}
