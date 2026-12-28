<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KhatmahResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $startPage = max(1, min(604, (int) ($this->start_page ?? 1)));
        $currentPage = max(1, min(604, (int) ($this->current_page ?? $startPage)));
        $totalToRead = max(1, 604 - $startPage + 1);

        $isCompleted = (bool) $this->is_completed;
        if ($isCompleted) {
            $progressPercentage = 100.0;
            $remainingPages = 0;
            $todayStartPage = 0;
            $todayEndPage = 0;
        } else {
            $readSoFar = max(0, $currentPage - $startPage);
            $progressPercentage = min(99.9, round(($readSoFar / $totalToRead) * 100, 1));
            $remainingPages = max(0, 604 - $currentPage + 1);
            $todayStartPage = $currentPage;
            $todayEndPage = min(604, $currentPage + max(1, (int) $this->daily_target_pages) - 1);
        }

        return [
            'id' => $this->id,
            'title' => $this->title ?? ('ختمة الـ ' . $this->target_days . ' يوماً'),
            'target_days' => $this->target_days,
            'start_page' => $this->start_page,
            'current_page' => $this->current_page,
            'daily_target_pages' => $this->daily_target_pages,
            'today_start_page' => $todayStartPage,
            'today_end_page' => $todayEndPage,
            'remaining_pages' => $remainingPages,
            'progress_percentage' => $progressPercentage,
            'start_date' => $this->start_date?->toDateString(),
            'expected_end_date' => $this->expected_end_date?->toDateString(),
            'is_completed' => $isCompleted,
            'is_active' => (bool) ($this->is_active ?? !$isCompleted),
            'bonus_pages' => $this->bonus_pages ?? 0,
        ];
    }
}
