<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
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
        $userId = $request->user()?->id;
        $khatmahs = $this->khatmahService->getAllByUser($userId);

        return response()->json([
            'status' => true,
            'message' => 'All khatmahs retrieved successfully',
            'data' => KhatmahResource::collection($khatmahs),
        ]);
    }

    public function current(Request $request): JsonResponse
    {
        $userId = $request->user()?->id;
        $khatmah = $this->khatmahService->getCurrentOrOrCreateDefault($userId);

        return response()->json([
            'status' => true,
            'message' => 'Current khatmah retrieved successfully',
            'data' => new KhatmahResource($khatmah),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'nullable|string|max:100',
            'target_days' => 'required|integer|min:1|max:365',
            'start_page' => 'nullable|integer|min:1|max:604',
        ]);

        $userId = $request->user()?->id;
        $startPage = $validated['start_page'] ?? 1;

        $khatmah = $this->khatmahService->startNewKhatmah(
            $userId,
            $validated['target_days'],
            $startPage,
            $validated['title'] ?? null
        );

        return response()->json([
            'status' => true,
            'message' => 'New khatmah plan created successfully',
            'data' => new KhatmahResource($khatmah),
        ], 201);
    }

    public function activate(int $id): JsonResponse
    {
        $khatmah = $this->khatmahService->activateKhatmah($id);
        if (!$khatmah) {
            return response()->json([
                'status' => false,
                'message' => 'الختمة غير موجودة',
            ], 404);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم تنشيط الختمة بنجاح',
            'data' => new KhatmahResource($khatmah),
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $deleted = $this->khatmahService->deleteKhatmah($id);
        if (!$deleted) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر حذف الختمة أو أنها غير موجودة',
            ], 404);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الختمة بنجاح',
        ]);
    }

    public function logProgress(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'from_page' => 'required|integer|min:1|max:604',
            'to_page' => 'required|integer|min:1|max:604|gte:from_page',
            'notes' => 'nullable|string|max:500',
        ]);

        $userId = $request->user()?->id;
        $currentKhatmah = $this->khatmahService->getCurrentOrOrCreateDefault($userId);

        $result = $this->khatmahService->logProgress(
            $currentKhatmah,
            $validated['from_page'],
            $validated['to_page'],
            $validated['notes'] ?? null,
            $userId
        );

        return response()->json([
            'status' => true,
            'message' => $result['message'],
            'bonus_pages' => $result['bonus_pages'],
            'data' => new KhatmahResource($result['khatmah']),
        ]);
    }
}
