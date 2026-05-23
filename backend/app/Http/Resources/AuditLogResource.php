<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AuditLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'user_id' => $this->actor_id,
            'actor_name' => $this->actor?->name,
            'action' => $this->properties['action'] ?? $this->event,
            'event' => $this->event,
            'entity_type' => $this->auditable_type,
            'entity_id' => $this->auditable_id,
            'before' => $this->properties['before'] ?? null,
            'after' => $this->properties['after'] ?? null,
            'reason' => $this->properties['reason'] ?? null,
            'properties' => $this->properties,
            'ip' => $this->ip,
            'user_agent' => $this->user_agent,
            'timestamp' => $this->created_at?->toISOString(),
        ];
    }
}
