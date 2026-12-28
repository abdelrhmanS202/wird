<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\DailySpiritualAuditResource;
use App\Models\DailySpiritualAudit;
use App\Models\WirdLog;
use Carbon\Carbon;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DailySpiritualAuditController extends Controller
{
    /**
     * Get or initialize today's spiritual audit (محاسبة النفس).
     * Automatically links with today's completed Quran wirds or khatmahs in DB
     * without overriding an explicit manual uncheck.
     */
    public function today(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = $user->userDateString();

        $audit = $this->findOrCreateAudit($user->id, $today);

        // Smart sync: only auto-check if not explicitly unchecked by user
        if (!$audit->wird_completed && $audit->wird_completion_source !== 'manual_unchecked') {
            $hasWirdLog = WirdLog::where('user_id', $user->id)
                ->where('log_date', $today)
                ->exists();

            if ($hasWirdLog) {
                $audit->update([
                    'wird_completed' => true,
                    'wird_completion_source' => $audit->wird_completion_source ?? 'daily_wird',
                ]);
                AnalyticsController::forgetUserCache($user->id);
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
        $tz = $user->timezone ?: config('app.timezone', 'Africa/Cairo');

        $validated = $request->validate([
            'question_id' => 'required|string|in:prayers,sunnah,wird,dhikr,sabah_adhkar,masaa_adhkar,gaze,charity,family,witr,forgiveness',
            'status' => 'nullable|boolean',
            'date' => 'nullable|date',
            'source' => 'nullable|string|max:50',
            'notes' => 'nullable|string|max:500',
        ]);

        $auditDate = !empty($validated['date'])
            ? Carbon::parse($validated['date'], $tz)->setTimezone($tz)->toDateString()
            : $today;
        $column = $validated['question_id'] . '_completed';

        $audit = DB::transaction(function () use ($user, $auditDate, $validated, $column) {
            $audit = $this->findOrCreateAudit($user->id, $auditDate);
            $audit = DailySpiritualAudit::where('id', $audit->id)->lockForUpdate()->first();

            $newVal = isset($validated['status'])
                ? (bool) $validated['status']
                : !$audit->{$column};

            $updateData = [$column => $newVal];
            if (in_array($validated['question_id'], ['sabah_adhkar', 'masaa_adhkar'], true) && $newVal) {
                $updateData['dhikr_completed'] = true;
            }
            if ($validated['question_id'] === 'wird') {
                if (!$newVal) {
                    $updateData['wird_completion_source'] = 'manual_unchecked';
                } elseif (!empty($validated['source'])) {
                    $updateData['wird_completion_source'] = $validated['source'];
                } elseif ($audit->wird_completion_source === 'manual_unchecked') {
                    $updateData['wird_completion_source'] = 'manual';
                }
            }
            if (isset($validated['notes'])) {
                $updateData['notes'] = $validated['notes'];
            }

            $audit->update($updateData);
            return $audit->fresh();
        });

        AnalyticsController::forgetUserCache($user->id);

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث بند المحاسبة بنجاح',
            'data' => new DailySpiritualAuditResource($audit),
        ]);
    }

    private function findOrCreateAudit(int $userId, string $auditDate): DailySpiritualAudit
    {
        try {
            return DailySpiritualAudit::firstOrCreate(
                [
                    'user_id' => $userId,
                    'audit_date' => $auditDate,
                ],
                [
                    'prayers_completed' => false,
                    'sunnah_completed' => false,
                    'wird_completed' => false,
                    'dhikr_completed' => false,
                    'sabah_adhkar_completed' => false,
                    'masaa_adhkar_completed' => false,
                    'gaze_completed' => false,
                    'charity_completed' => false,
                    'family_completed' => false,
                    'witr_completed' => false,
                    'forgiveness_completed' => false,
                    'wird_completion_source' => null,
                ]
            );
        } catch (QueryException) {
            return DailySpiritualAudit::where('user_id', $userId)
                ->where('audit_date', $auditDate)
                ->firstOrFail();
        }
    }

    /**
     * Paginated history of past spiritual audits.
     */
    public function history(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'limit' => 'nullable|integer|min:1|max:60',
        ]);
        $limit = (int) ($validated['limit'] ?? 15);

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
