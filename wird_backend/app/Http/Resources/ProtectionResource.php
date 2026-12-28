<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProtectionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'is_web_protection_enabled' => (bool) $this->is_web_protection_enabled,
            'is_app_protection_enabled' => (bool) $this->is_app_protection_enabled,
            'is_keyword_filtering_enabled' => (bool) $this->is_keyword_filtering_enabled,
            'block_social_during_prayer' => (bool) $this->block_social_during_prayer,
            'prayer_block_duration_minutes' => (int) $this->prayer_block_duration_minutes,
            'block_social_during_wird' => (bool) $this->block_social_during_wird,
            'social_reminder_interval_minutes' => (int) $this->social_reminder_interval_minutes,
            'preferred_dns_provider' => $this->preferred_dns_provider ?? 'cloudflare_family',
            'block_duration_minutes' => (int) $this->block_duration_minutes,
            'temptation_apps' => $this->temptation_apps ?? [],
            'custom_websites' => $this->custom_websites ?? [],
            'custom_keywords' => $this->custom_keywords ?? [],
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
