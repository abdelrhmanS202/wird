<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HifzResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title ?? "حفظ سورة {$this->surah_name}",
            'surah_number' => $this->surah_number,
            'surah_name' => $this->surah_name,
            'start_ayah' => $this->start_ayah,
            'end_ayah' => $this->end_ayah,
            'total_ayahs' => max(1, $this->end_ayah - $this->start_ayah + 1),
            'target_repeats' => $this->target_repeats,
            'completed_repeats' => $this->completed_repeats,
            'progress_percentage' => $this->progress_percentage,
            'selected_sheikh_id' => $this->selected_sheikh_id,
            'echo_pause_enabled' => $this->echo_pause_enabled,
            'echo_pause_seconds' => $this->echo_pause_seconds,
            'status' => $this->status,
            'mastery_score' => $this->mastery_score,
            'is_active' => $this->is_active,
            'last_practiced_at' => $this->last_practiced_at?->toIso8601String(),
            'next_review_at' => $this->next_review_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
