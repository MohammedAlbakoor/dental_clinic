<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NotificationPreferenceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category' => $this->category,
            'in_app_enabled' => (bool) $this->in_app_enabled,
            'push_enabled' => (bool) $this->push_enabled,
            'email_enabled' => (bool) $this->email_enabled,
            'reminder_minutes' => (int) $this->reminder_minutes,
            'quiet_hours_start' => $this->quiet_hours_start,
            'quiet_hours_end' => $this->quiet_hours_end,
            'metadata' => $this->metadata ?? (object) [],
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
