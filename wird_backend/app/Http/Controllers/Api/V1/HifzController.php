<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Hifz\RecordHifzSessionRequest;
use App\Http\Requests\Hifz\StoreHifzPlanRequest;
use App\Http\Resources\HifzResource;
use App\Http\Resources\HifzSessionResource;
use App\Models\HifzPlan;
use App\Models\HifzSession;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class HifzController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $plans = HifzPlan::where('user_id', $userId)
            ->orderByDesc('is_active')
            ->orderByDesc('updated_at')
            ->limit(100)
            ->get();

        if ($plans->isEmpty()) {
            $default = $this->createDefaultPlan($userId);
            $plans = collect([$default]);
        }

        return response()->json([
            'status' => true,
            'message' => 'Hifz plans retrieved successfully',
            'data' => HifzResource::collection($plans),
        ]);
    }

    public function current(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $plan = HifzPlan::where('user_id', $userId)
            ->where('is_active', true)
            ->first();

        if (!$plan) {
            $plan = HifzPlan::where('user_id', $userId)
                ->latest()
                ->first();
        }

        if (!$plan) {
            $plan = $this->createDefaultPlan($userId);
        }

        return response()->json([
            'status' => true,
            'message' => 'Current hifz plan retrieved successfully',
            'data' => new HifzResource($plan),
        ]);
    }

    public function sessions(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'limit' => 'nullable|integer|min:1|max:100',
            'hifz_plan_id' => 'nullable|integer|min:1',
        ]);
        $limit = (int) ($validated['limit'] ?? 20);

        $sessions = HifzSession::where('user_id', $user->id)
            ->when(isset($validated['hifz_plan_id']), fn($q) => $q->where('hifz_plan_id', $validated['hifz_plan_id']))
            ->orderBy('id', 'desc')
            ->paginate($limit);

        return response()->json([
            'status' => true,
            'data' => HifzSessionResource::collection($sessions->items()),
            'pagination' => [
                'current_page' => $sessions->currentPage(),
                'last_page' => $sessions->lastPage(),
                'total' => $sessions->total(),
                'per_page' => $sessions->perPage(),
            ],
        ]);
    }

    public function store(StoreHifzPlanRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = $request->user();
        $userId = $user->id;
        $nowUtc = now('UTC');

        return DB::transaction(function () use ($validated, $userId, $nowUtc) {
            User::where('id', $userId)->lockForUpdate()->first();
            // Deactivate previous active plans for this user only
            HifzPlan::where('user_id', $userId)->update(['is_active' => false]);

            $plan = HifzPlan::create([
                'user_id' => $userId,
                'title' => $validated['title'] ?? "حفظ {$validated['surah_name']} ({$validated['start_ayah']}-{$validated['end_ayah']})",
                'surah_number' => $validated['surah_number'],
                'surah_name' => $validated['surah_name'],
                'start_ayah' => $validated['start_ayah'],
                'end_ayah' => $validated['end_ayah'],
                'target_repeats' => $validated['target_repeats'] ?? 5,
                'completed_repeats' => 0,
                'selected_sheikh_id' => $validated['selected_sheikh_id'] ?? 'minshawy',
                'echo_pause_enabled' => $validated['echo_pause_enabled'] ?? true,
                'echo_pause_seconds' => $validated['echo_pause_seconds'] ?? 3,
                'status' => 'in_progress',
                'mastery_score' => 0,
                'is_active' => true,
                'last_practiced_at' => null,
                'next_review_at' => $nowUtc->copy()->addDay(),
            ]);

            return response()->json([
                'status' => true,
                'message' => 'Hifz plan created successfully',
                'data' => new HifzResource($plan),
            ], 201);
        });
    }

    public function activate(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $plan = DB::transaction(function () use ($userId, $id) {
            User::where('id', $userId)->lockForUpdate()->first();
            $plan = HifzPlan::where('user_id', $userId)->find($id);
            if (!$plan) {
                return null;
            }
            HifzPlan::where('user_id', $userId)->update(['is_active' => false]);
            $plan->update(['is_active' => true]);
            return $plan->fresh();
        });

        if (!$plan) {
            return response()->json([
                'status' => false,
                'message' => 'خطة الحفظ غير موجودة أو غير مصرح بالوصول إليها',
            ], 404);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم تفعيل خطة الحفظ بنجاح',
            'data' => new HifzResource($plan),
        ]);
    }

    public function recordSession(RecordHifzSessionRequest $request): JsonResponse
    {
        $user = $request->user();
        $userId = $user->id;
        $nowUtc = now('UTC');

        $validated = $request->validated();

        return DB::transaction(function () use ($validated, $userId, $nowUtc) {
            $plan = HifzPlan::where('user_id', $userId)
                ->where('id', $validated['hifz_plan_id'])
                ->lockForUpdate()
                ->first();

            if (!$plan) {
                return response()->json([
                    'status' => false,
                    'message' => 'خطة الحفظ المحددة غير موجودة أو غير تابعة لهذا الحساب',
                ], 404);
            }

            $session = HifzSession::create([
                'hifz_plan_id' => $plan->id,
                'user_id' => $userId,
                'session_type' => $validated['session_type'],
                'repetitions_completed' => $validated['repetitions_completed'] ?? 1,
                'duration_seconds' => $validated['duration_seconds'] ?? 0,
                'test_score' => $validated['test_score'] ?? null,
            ]);

            // Update plan progress atomically under row lock
            $addRepeats = $validated['repetitions_completed'] ?? 1;
            $plan->completed_repeats = min($plan->target_repeats, $plan->completed_repeats + $addRepeats);
            $plan->last_practiced_at = $nowUtc;

            $isRepeatsDone = ($plan->completed_repeats >= $plan->target_repeats);

            if (isset($validated['test_score'])) {
                $incomingScore = (int) $validated['test_score'];
                $plan->mastery_score = $plan->status === 'completed'
                    ? max((int) ($plan->mastery_score ?? 0), $incomingScore)
                    : $incomingScore;
                if ($incomingScore >= 85 && $isRepeatsDone) {
                    $plan->status = 'completed';
                    $plan->next_review_at = $nowUtc->copy()->addDays(3);
                } elseif ($isRepeatsDone && $plan->status !== 'completed') {
                    $plan->status = 'needs_review';
                    $plan->next_review_at = $nowUtc->copy()->addDay();
                }
            } elseif ($isRepeatsDone && $plan->status !== 'completed') {
                $plan->status = 'needs_review';
                $plan->next_review_at = $nowUtc->copy()->addDay();
            }

            $plan->save();

            return response()->json([
                'status' => true,
                'message' => 'Session recorded successfully',
                'data' => [
                    'plan' => new HifzResource($plan),
                    'session_id' => $session->id,
                ],
            ]);
        });
    }

    public function destroy(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $deleted = DB::transaction(function () use ($userId, $id) {
            User::where('id', $userId)->lockForUpdate()->first();
            $plan = HifzPlan::where('user_id', $userId)->find($id);
            if (!$plan) {
                return false;
            }
            $wasActive = $plan->is_active;
            $plan->delete();

            if ($wasActive) {
                $next = HifzPlan::where('user_id', $userId)
                    ->latest()
                    ->first();
                if ($next) {
                    $next->update(['is_active' => true]);
                }
            }
            return true;
        });

        if (!$deleted) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر العثور على خطة الحفظ',
            ], 404);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم حذف خطة الحفظ بنجاح',
        ]);
    }

    private function createDefaultPlan(int $userId): HifzPlan
    {
        return DB::transaction(function () use ($userId) {
            User::where('id', $userId)->lockForUpdate()->first();
            $existing = HifzPlan::where('user_id', $userId)->latest('id')->first();
            if ($existing) {
                return $existing;
            }
            $nowUtc = now('UTC');

            return HifzPlan::create([
                'user_id' => $userId,
                'title' => 'حفظ سورة الفاتحة',
                'surah_number' => 1,
                'surah_name' => 'الفاتحة',
                'start_ayah' => 1,
                'end_ayah' => 7,
                'target_repeats' => 5,
                'completed_repeats' => 0,
                'selected_sheikh_id' => 'minshawy',
                'echo_pause_enabled' => true,
                'echo_pause_seconds' => 3,
                'status' => 'in_progress',
                'mastery_score' => 0,
                'is_active' => true,
                'last_practiced_at' => null,
                'next_review_at' => $nowUtc->copy()->addDay(),
            ]);
        });
    }
}
