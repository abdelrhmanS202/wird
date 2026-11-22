<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KhatmahResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title ?? ('ختمة الـ ' . $this->target_days . ' يوماً'),
            'target_days' => $this->target_days,
            'start_page' => $this->start_page,
            'current_page' => $this->current_page,
            'daily_target_pages' => $this->daily_target_pages,
            'today_start_page' => $this->current_page,
            'today_end_page' => min(604, $this->current_page + $this->daily_target_pages - 1),
            'remaining_pages' => max(0, 604 - $this->current_page),
            'progress_percentage' => round(($this->current_page / 604) * 100, 1),
            'start_date' => $this->start_date?->toDateString(),
            'expected_end_date' => $this->expected_end_date?->toDateString(),
            'is_completed' => (bool) $this->is_completed,
            'bonus_pages' => $this->bonus_pages ?? 0,
        ];
    }
}
