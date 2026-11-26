<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class WirdLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'wird_id' => $this->wird_id,
            'khatmah_id' => $this->khatmah_id,
            'log_date' => $this->log_date?->toDateString(),
            'from_page' => $this->from_page,
            'to_page' => $this->to_page,
            'actual_units' => $this->actual_units,
            'bonus_units' => $this->bonus_units,
            'reading_mode' => $this->reading_mode,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
