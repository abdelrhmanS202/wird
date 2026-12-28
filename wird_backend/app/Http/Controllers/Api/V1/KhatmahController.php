<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Khatmah\LogKhatmahProgressRequest;
use App\Http\Requests\Khatmah\StoreKhatmahRequest;
use App\Http\Resources\KhatmahResource;
use App\Services\KhatmahService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class KhatmahController extends Controller
{
    public function __construct(
        protected KhatmahService $khatmahService
    ) {}

    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $khatmahs = $this->khatmahService->getAllByUser($userId);

        return response()->json([
            'status' => true,
            'message' => 'All khatmahs retrieved successfully',
            'data' => KhatmahResource::collection($khatmahs),
        ]);
    }

    public function current(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $khatmah = $this->khatmahService->getCurrentOrCreateDefault($userId);

        return response()->json([
            'status' => true,
            'message' => 'Current khatmah retrieved successfully',
            'data' => new KhatmahResource($khatmah),
        ]);
    }

    public function logs(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $validated = $request->validate([
            'limit' => 'nullable|integer|min:1|max:100',
            'khatmah_id' => 'nullable|integer|min:1',
        ]);
        $limit = (int) ($validated['limit'] ?? 20);

        $logsQuery = \App\Models\WirdLog::where('user_id', $userId)
            ->whereNotNull('khatmah_id')
            ->when(isset($validated['khatmah_id']), fn($q) => $q->where('khatmah_id', $validated['khatmah_id']))
            ->orderBy('log_date', 'desc')
            ->orderBy('id', 'desc');

        $paginated = $logsQuery->paginate($limit);

        return response()->json([
            'status' => true,
            'data' => \App\Http\Resources\WirdLogResource::collection($paginated->items()),
            'pagination' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'total' => $paginated->total(),
                'per_page' => $paginated->perPage(),
            ],
        ]);
    }

    public function store(StoreKhatmahRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $userId = $request->user()->id;
        $startPage = $validated['start_page'] ?? 1;

        $khatmah = $this->khatmahService->startNewKhatmah(
            $userId,
            $validated['target_days'],
            $startPage,
            $validated['title'] ?? null
        );

        AnalyticsController::forgetUserCache($userId);

        return response()->json([
            'status' => true,
            'message' => 'New khatmah plan created successfully',
            'data' => new KhatmahResource($khatmah),
        ], 201);
    }

    public function activate(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $khatmah = $this->khatmahService->activateKhatmah($id, $userId);
        if (!$khatmah) {
            return response()->json([
                'status' => false,
                'message' => 'الختمة غير موجودة أو غير مصرح بالوصول إليها',
            ], 404);
        }

        if (is_array($khatmah) && !empty($khatmah['error'])) {
            return response()->json([
                'status' => false,
                'message' => $khatmah['error'],
            ], 422);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم تنشيط الختمة بنجاح',
            'data' => new KhatmahResource($khatmah),
        ]);
    }

    public function destroy(int $id, Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $deleted = $this->khatmahService->deleteKhatmah($id, $userId);
        if (!$deleted) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر حذف الختمة أو أنها غير موجودة',
            ], 404);
        }

        AnalyticsController::forgetUserCache($userId);

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الختمة بنجاح',
        ]);
    }

    public function logProgress(LogKhatmahProgressRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = $request->user();
        $userId = $user->id;
        $currentKhatmah = !empty($validated['khatmah_id'])
            ? $user->khatmahs()->find((int) $validated['khatmah_id'])
            : null;
        if (!$currentKhatmah) {
            $currentKhatmah = $this->khatmahService->getCurrentOrCreateDefault($userId);
        }

        $logDate = !empty($validated['log_date'])
            ? $user->parseUserDate($validated['log_date'])
            : null;

        $result = $this->khatmahService->logProgress(
            $currentKhatmah,
            $validated['from_page'],
            $validated['to_page'],
            $validated['notes'] ?? null,
            $userId,
            true,
            $logDate
        );

        if (!empty($result['error'])) {
            return response()->json([
                'status' => false,
                'message' => $result['error'],
            ], 422);
        }

        AnalyticsController::forgetUserCache($userId);

        return response()->json([
            'status' => true,
            'message' => $result['message'],
            'bonus_pages' => $result['bonus_pages'],
            'data' => new KhatmahResource($result['khatmah']),
        ]);
    }
}
