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
            $default = $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
            return collect([$default]);
        }
        return $khatmahs;
    }

    public function getCurrentOrOrCreateDefault(int $userId): Khatmah
    {
        $existing = $this->repository->getCurrentByUser($userId);
        if ($existing) {
            return $existing;
        }

        return $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
    }

    public function startNewKhatmah(int $userId, int $targetDays, int $startPage = 1, ?string $title = null): Khatmah
    {
        return DB::transaction(function () use ($userId, $targetDays, $startPage, $title) {
            $user = User::where('id', $userId)->lockForUpdate()->first();
            $startPage = max(1, min(604, $startPage));
            $remainingPages = max(1, 604 - $startPage + 1);
            $dailyTarget = (int) ceil($remainingPages / max(1, $targetDays));
            
            $startDate = $user ? $user->userToday() : Carbon::today();
            $expectedEndDate = $startDate->copy()->addDays($targetDays);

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

    public function activateKhatmah(int $id, int $userId): ?Khatmah
    {
        return DB::transaction(function () use ($id, $userId) {
            $khatmah = $this->repository->findByIdAndUser($id, $userId);
            if (!$khatmah) {
                return null;
            }
            return $this->repository->activate($khatmah);
        });
    }

    public function deleteKhatmah(int $id, int $userId): bool
    {
        $khatmah = $this->repository->findByIdAndUser($id, $userId);
        if (!$khatmah) {
            return false;
        }
        return $this->repository->delete($khatmah);
    }

    public function logProgress(
        Khatmah $khatmah,
        int $fromPage,
        int $toPage,
        ?string $notes = null,
        int $userId = null
    ): array {
        return DB::transaction(function () use ($khatmah, $fromPage, $toPage, $notes, $userId) {
            $userId = $userId ?? $khatmah->user_id;
            $user = User::find($userId);
            $today = $user ? $user->userDateString() : Carbon::today()->toDateString();

            // Lock khatmah record for update to prevent concurrent progression races
            $lockedKhatmah = Khatmah::where('id', $khatmah->id)->lockForUpdate()->first();
            $actualRead = max(1, $toPage - $fromPage + 1);
            $dailyTarget = max(1, $lockedKhatmah->daily_target_pages);

            $todayReadSoFar = WirdLog::where('khatmah_id', $lockedKhatmah->id)
                ->where('log_date', $today)
                ->sum('actual_units');

            $newTotalReadToday = $todayReadSoFar + $actualRead;
            $bonus = $newTotalReadToday > $dailyTarget
                ? max(0, $newTotalReadToday - max($dailyTarget, $todayReadSoFar))
                : 0;

            $nextPage = min(604, $toPage + 1);
            $isFinished = ($toPage >= 604);

            // Record log atomically
            WirdLog::create([
                'user_id' => $userId,
                'khatmah_id' => $lockedKhatmah->id,
                'log_date' => $today,
                'from_page' => $fromPage,
                'to_page' => $toPage,
                'actual_units' => $actualRead,
                'bonus_units' => $bonus,
                'reading_mode' => 'in_app',
                'notes' => $notes,
            ]);

            // Update Khatmah state
            $updatedKhatmah = $this->repository->update($lockedKhatmah, [
                'current_page' => $nextPage,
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
