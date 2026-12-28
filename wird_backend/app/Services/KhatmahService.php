<?php

namespace App\Services;

use App\Models\Khatmah;
use App\Models\User;
use App\Models\WirdLog;
use App\Repositories\Contracts\KhatmahRepositoryInterface;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class KhatmahService
{
    public function __construct(
        protected KhatmahRepositoryInterface $repository
    ) {}

    public function getAllByUser(int $userId)
    {
        $khatmahs = $this->repository->getAllByUser($userId);
        if ($khatmahs->isEmpty()) {
            return DB::transaction(function () use ($userId) {
                User::where('id', $userId)->lockForUpdate()->first();
                $rechecked = $this->repository->getAllByUser($userId);
                if ($rechecked->isNotEmpty()) {
                    return $rechecked;
                }
                $default = $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
                return collect([$default]);
            });
        }
        return $khatmahs;
    }

    public function getCurrentOrCreateDefault(int $userId): Khatmah
    {
        $existing = $this->repository->getCurrentByUser($userId);
        if ($existing) {
            return $existing;
        }

        return DB::transaction(function () use ($userId) {
            User::where('id', $userId)->lockForUpdate()->first();
            $rechecked = $this->repository->getCurrentByUser($userId);
            if ($rechecked) {
                return $rechecked;
            }
            return $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
        });
    }

    /**
     * Backward-compatible alias for getCurrentOrCreateDefault.
     */
    public function getCurrentOrOrCreateDefault(int $userId): Khatmah
    {
        return $this->getCurrentOrCreateDefault($userId);
    }

    public function startNewKhatmah(int $userId, int $targetDays, int $startPage = 1, ?string $title = null): Khatmah
    {
        return DB::transaction(function () use ($userId, $targetDays, $startPage, $title) {
            $user = User::where('id', $userId)->lockForUpdate()->first();
            $startPage = max(1, min(604, $startPage));
            $remainingPages = max(1, 604 - $startPage + 1);
            $dailyTarget = (int) ceil($remainingPages / max(1, $targetDays));
            
            $startDate = $user ? $user->userToday() : Carbon::today();
            $expectedEndDate = $startDate->copy()->addDays(max(0, $targetDays - 1));

            // Deactivate previous active khatmahs safely within transaction
            $this->repository->deactivatePreviousActive($userId);

            $defaultTitle = $title ?: "ختمة الـ {$targetDays} يوماً";

            return $this->repository->create([
                'user_id' => $userId,
                'title' => $defaultTitle,
                'target_days' => $targetDays,
                'start_page' => $startPage,
                'current_page' => $startPage,
                'daily_target_pages' => $dailyTarget,
                'start_date' => $startDate->toDateString(),
                'expected_end_date' => $expectedEndDate->toDateString(),
                'is_completed' => false,
                'is_active' => true,
                'bonus_pages' => 0,
            ]);
        });
    }

    /**
     * Activate an incomplete khatmah. Returns null if not found, or ['error' => ...] if already completed.
     */
    public function activateKhatmah(int $id, int $userId): Khatmah|array|null
    {
        return DB::transaction(function () use ($id, $userId) {
            $khatmah = $this->repository->findByIdAndUser($id, $userId);
            if (!$khatmah) {
                return null;
            }
            if ($khatmah->is_completed) {
                return [
                    'error' => 'لا يمكن تنشيط ختمة مكتملة بالفعل.',
                ];
            }
            return $this->repository->activate($khatmah);
        });
    }

    public function deleteKhatmah(int $id, int $userId): bool
    {
        return DB::transaction(function () use ($id, $userId) {
            $khatmah = $this->repository->findByIdAndUser($id, $userId);
            if (!$khatmah) {
                return false;
            }
            $wasActive = (bool) $khatmah->is_active;
            $deleted = $this->repository->delete($khatmah);

            if ($deleted && $wasActive) {
                $next = Khatmah::where('user_id', $userId)
                    ->where('is_completed', false)
                    ->latest('id')
                    ->first();

                if ($next) {
                    $this->repository->activate($next);
                }
            }

            return $deleted;
        });
    }

    public function logProgress(
        Khatmah $khatmah,
        int $fromPage,
        int $toPage,
        ?string $notes = null,
        ?int $userId = null,
        bool $enforceSequentialStart = false,
        ?string $logDate = null
    ): array {
        return DB::transaction(function () use ($khatmah, $fromPage, $toPage, $notes, $userId, $enforceSequentialStart, $logDate) {
            $effectiveUserId = $userId ?? $khatmah->user_id;
            if ((int) $khatmah->user_id !== (int) $effectiveUserId) {
                throw new \Illuminate\Auth\Access\AuthorizationException('Unauthorized khatmah access.');
            }

            $user = User::find($effectiveUserId);
            $effectiveDate = $logDate ?: ($user ? $user->userDateString() : Carbon::today()->toDateString());

            // Lock khatmah record for update and verify ownership inside transaction
            $lockedKhatmah = Khatmah::where('id', $khatmah->id)
                ->where('user_id', $effectiveUserId)
                ->lockForUpdate()
                ->firstOrFail();

            if ($enforceSequentialStart && $fromPage < $lockedKhatmah->current_page) {
                return [
                    'error' => "صفحة البداية ({$fromPage}) تسبق صفحتك الحالية ({$lockedKhatmah->current_page}) في الختمة.",
                    'khatmah' => $lockedKhatmah,
                    'bonus_pages' => 0,
                ];
            }

            if ($lockedKhatmah->is_completed) {
                return [
                    'khatmah' => $lockedKhatmah,
                    'bonus_pages' => 0,
                    'message' => 'مبارك! هذه الختمة مكتملة بالفعل.',
                ];
            }

            $actualRead = max(1, $toPage - $fromPage + 1);
            $dailyTarget = max(1, $lockedKhatmah->daily_target_pages);

            $todayReadSoFar = WirdLog::where('khatmah_id', $lockedKhatmah->id)
                ->where('log_date', $effectiveDate)
                ->sum('actual_units');

            $newTotalReadToday = $todayReadSoFar + $actualRead;
            $bonus = $newTotalReadToday > $dailyTarget
                ? max(0, $newTotalReadToday - max($dailyTarget, $todayReadSoFar))
                : 0;

            $nextPage = min(604, $toPage + 1);
            $resolvedCurrentPage = max((int) $lockedKhatmah->current_page, $nextPage);
            $isFinished = ($toPage >= 604);

            // Record log atomically
            WirdLog::create([
                'user_id' => $effectiveUserId,
                'khatmah_id' => $lockedKhatmah->id,
                'log_date' => $effectiveDate,
                'from_page' => $fromPage,
                'to_page' => $toPage,
                'actual_units' => $actualRead,
                'bonus_units' => $bonus,
                'reading_mode' => 'in_app',
                'notes' => $notes,
            ]);

            // Update Khatmah state without rewinding current_page
            $updatedKhatmah = $this->repository->update($lockedKhatmah, [
                'current_page' => $resolvedCurrentPage,
                'is_completed' => $isFinished,
                'is_active' => !$isFinished,
                'bonus_pages' => $lockedKhatmah->bonus_pages + $bonus,
            ]);

            return [
                'khatmah' => $updatedKhatmah,
                'bonus_pages' => $bonus,
                'message' => $bonus > 0
                    ? "ثبتك الله، أحسنت! قرأت {$bonus} صفحة إضافية كبونص تشجيعي!"
                    : "تم تسجيل وردك اليومي بنجاح، تقبل الله طاعتك.",
            ];
        });
    }
}
