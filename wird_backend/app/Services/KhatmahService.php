<?php

namespace App\Services;

use App\Models\Khatmah;
use App\Models\WirdLog;
use App\Repositories\Contracts\KhatmahRepositoryInterface;
use Carbon\Carbon;

class KhatmahService
{
    public function __construct(
        protected KhatmahRepositoryInterface $repository
    ) {}

    public function getAllByUser(?int $userId)
    {
        $khatmahs = $this->repository->getAllByUser($userId);
        if ($khatmahs->isEmpty()) {
            $default = $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
            return collect([$default]);
        }
        return $khatmahs;
    }

    public function getCurrentOrOrCreateDefault(?int $userId): Khatmah
    {
        $existing = $this->repository->getCurrentByUser($userId);
        if ($existing) {
            return $existing;
        }

        return $this->startNewKhatmah($userId, 30, 1, 'الختمة الأولى (30 يوماً)');
    }

    public function startNewKhatmah(?int $userId, int $targetDays, int $startPage = 1, ?string $title = null): Khatmah
    {
        $startPage = max(1, min(604, $startPage));
        $remainingPages = max(1, 604 - $startPage + 1);
        $dailyTarget = (int) ceil($remainingPages / max(1, $targetDays));
        $startDate = Carbon::today();
        $expectedEndDate = $startDate->copy()->addDays($targetDays);

        // Deactivate previous active khatmahs so the new one is the primary active khatmah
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
            'bonus_pages' => 0,
        ]);
    }

    public function activateKhatmah(int $id): ?Khatmah
    {
        $khatmah = $this->repository->findById($id);
        if (!$khatmah) {
            return null;
        }
        return $this->repository->activate($khatmah);
    }

    public function deleteKhatmah(int $id): bool
    {
        $khatmah = $this->repository->findById($id);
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
        ?int $userId = null
    ): array {
        $actualRead = max(1, $toPage - $fromPage + 1);
        $dailyTarget = $khatmah->daily_target_pages;
        $bonus = $actualRead > $dailyTarget ? $actualRead - $dailyTarget : 0;

        $nextPage = min(604, $toPage + 1);
        $isFinished = ($toPage >= 604);

        // Record log
        WirdLog::create([
            'user_id' => $userId,
            'khatmah_id' => $khatmah->id,
            'log_date' => Carbon::today()->toDateString(),
            'from_page' => $fromPage,
            'to_page' => $toPage,
            'actual_units' => $actualRead,
            'bonus_units' => $bonus,
            'reading_mode' => 'in_app',
            'notes' => $notes,
        ]);

        // Update Khatmah state
        $updatedKhatmah = $this->repository->update($khatmah, [
            'current_page' => $nextPage,
            'is_completed' => $isFinished,
            'bonus_pages' => $khatmah->bonus_pages + $bonus,
        ]);

        return [
            'khatmah' => $updatedKhatmah,
            'bonus_pages' => $bonus,
            'message' => $bonus > 0
                ? "ثبتك الله، أحسنت! قرأت {$bonus} صفحة إضافية كبونص تشجيعي!"
                : "تم تسجيل وردك اليومي بنجاح، تقبل الله طاعتك.",
        ];
    }
}
