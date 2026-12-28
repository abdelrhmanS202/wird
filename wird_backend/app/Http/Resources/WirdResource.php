<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class WirdResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'title' => $this->title,
            'type' => $this->type,
            'schedule_type' => $this->schedule_type ?? 'fixed_time',
            'fixed_time' => $this->fixed_time,
            'prayer_name' => $this->prayer_name,
            'offset_minutes' => (int) ($this->offset_minutes ?? 0),
            'pre_alarm_minutes' => (int) ($this->pre_alarm_minutes ?? 10),
            'sleep_guard_mode' => $this->sleep_guard_mode ?? 'auto_block',
            'sleep_snooze_minutes' => (int) ($this->sleep_snooze_minutes ?? 10),
            'block_social_media' => (bool) ($this->block_social_media ?? ($this->type === 'sleep')),
            'block_before_minutes' => (int) ($this->block_before_minutes ?? 0),
            'alert_sound_raw' => $this->alert_sound_raw,
            'alert_ring_mode' => $this->alert_ring_mode ?? 'app_sound',
            'ring_on_silent' => (bool) ($this->ring_on_silent ?? false),
            'boost_volume' => (bool) ($this->boost_volume ?? false),
            'custom_sound_name' => $this->custom_sound_name,
            'target_units' => (int) ($this->target_units ?? 1),
            'unit_label' => $this->unit_label ?? 'صفحة',
            'frequency' => $this->frequency ?? 'daily',
            'selected_days' => $this->selected_days,
            'duration_plan' => $this->duration_plan ?? 'lifetime',
            'media_link' => $this->media_link,
            'current_page' => (int) ($this->current_page ?? 1),
            'pending_physical_pledge' => (bool) $this->pending_physical_pledge,
            'is_active' => (bool) $this->is_active,
            'is_completed_today' => (bool) ($this->is_completed_today ?? false),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
