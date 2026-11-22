<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\HifzResource;
use App\Models\HifzPlan;
use App\Models\HifzSession;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HifzController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()?->id;
        $plans = HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->orderByDesc('is_active')
            ->orderByDesc('updated_at')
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
        $userId = $request->user()?->id;
        $plan = HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->where('is_active', true)
            ->first();

        if (!$plan) {
            $plan = HifzPlan::query()
                ->when($userId, fn($q) => $q->where('user_id', $userId))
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

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'nullable|string|max:100',
            'surah_number' => 'required|integer|min:1|max:114',
            'surah_name' => 'required|string|max:100',
            'start_ayah' => 'required|integer|min:1',
            'end_ayah' => 'required|integer|gte:start_ayah',
            'target_repeats' => 'nullable|integer|min:1|max:100',
            'selected_sheikh_id' => 'nullable|string|max:50',
            'echo_pause_enabled' => 'nullable|boolean',
            'echo_pause_seconds' => 'nullable|integer|min:0|max:30',
        ]);

        $userId = $request->user()?->id;

        // Deactivate previous active plans
        HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->update(['is_active' => false]);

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
            'next_review_at' => Carbon::now()->addDay(),
        ]);

        return response()->json([
            'status' => true,
            'message' => 'Hifz plan created successfully',
            'data' => new HifzResource($plan),
        ], 201);
    }

    public function activate(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()?->id;
        $plan = HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->find($id);

        if (!$plan) {
            return response()->json([
                'status' => false,
                'message' => 'خطة الحفظ غير موجودة',
            ], 404);
        }

        HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->update(['is_active' => false]);

        $plan->update(['is_active' => true]);

        return response()->json([
            'status' => true,
            'message' => 'تم تفعيل خطة الحفظ بنجاح',
            'data' => new HifzResource($plan),
        ]);
    }

    public function recordSession(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'hifz_plan_id' => 'required|integer|exists:hifz_plans,id',
            'session_type' => 'required|string|in:sheikh_listening,echo_repetition,self_test',
            'repetitions_completed' => 'nullable|integer|min:1',
            'duration_seconds' => 'nullable|integer|min:0',
            'test_score' => 'nullable|integer|min:0|max:100',
        ]);

        $userId = $request->user()?->id;
        $plan = HifzPlan::find($validated['hifz_plan_id']);

        $session = HifzSession::create([
            'hifz_plan_id' => $plan->id,
            'user_id' => $userId,
            'session_type' => $validated['session_type'],
            'repetitions_completed' => $validated['repetitions_completed'] ?? 1,
            'duration_seconds' => $validated['duration_seconds'] ?? 0,
            'test_score' => $validated['test_score'] ?? null,
        ]);

        // Update plan progress
        $addRepeats = $validated['repetitions_completed'] ?? 1;
        $plan->completed_repeats = min($plan->target_repeats, $plan->completed_repeats + $addRepeats);
        $plan->last_practiced_at = Carbon::now();

        if (isset($validated['test_score'])) {
            $plan->mastery_score = $validated['test_score'];
            if ($validated['test_score'] >= 85 && $plan->completed_repeats >= $plan->target_repeats) {
                $plan->status = 'completed';
                $plan->next_review_at = Carbon::now()->addDays(3);
            }
        } elseif ($plan->completed_repeats >= $plan->target_repeats) {
            $plan->status = 'needs_review';
            $plan->next_review_at = Carbon::now()->addDay();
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
    }

    public function destroy(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()?->id;
        $plan = HifzPlan::query()
            ->when($userId, fn($q) => $q->where('user_id', $userId))
            ->find($id);

        if (!$plan) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر العثور على خطة الحفظ',
            ], 404);
        }

        $wasActive = $plan->is_active;
        $plan->delete();

        if ($wasActive) {
            $next = HifzPlan::query()
                ->when($userId, fn($q) => $q->where('user_id', $userId))
                ->latest()
                ->first();
            if ($next) {
                $next->update(['is_active' => true]);
            }
        }

        return response()->json([
            'status' => true,
            'message' => 'تم حذف خطة الحفظ بنجاح',
        ]);
    }

    private function createDefaultPlan(?int $userId): HifzPlan
    {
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
            'next_review_at' => Carbon::now()->addDay(),
        ]);
    }
}
