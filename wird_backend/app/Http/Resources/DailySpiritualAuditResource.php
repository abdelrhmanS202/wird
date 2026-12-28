<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DailySpiritualAuditResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'audit_date' => $this->audit_date?->toDateString(),
            'prayers_completed' => (bool) $this->prayers_completed,
            'sunnah_completed' => (bool) $this->sunnah_completed,
            'wird_completed' => (bool) $this->wird_completed,
            'dhikr_completed' => (bool) $this->dhikr_completed,
            'sabah_adhkar_completed' => (bool) $this->sabah_adhkar_completed,
            'masaa_adhkar_completed' => (bool) $this->masaa_adhkar_completed,
            'gaze_completed' => (bool) $this->gaze_completed,
            'charity_completed' => (bool) $this->charity_completed,
            'family_completed' => (bool) $this->family_completed,
            'witr_completed' => (bool) $this->witr_completed,
            'forgiveness_completed' => (bool) $this->forgiveness_completed,
            'wird_completion_source' => $this->wird_completion_source,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
