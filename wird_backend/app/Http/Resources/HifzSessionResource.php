<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HifzSessionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'hifz_plan_id' => $this->hifz_plan_id,
            'user_id' => $this->user_id,
            'session_type' => $this->session_type,
            'repetitions_completed' => (int) $this->repetitions_completed,
            'duration_seconds' => (int) $this->duration_seconds,
            'test_score' => $this->test_score !== null ? (int) $this->test_score : null,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
