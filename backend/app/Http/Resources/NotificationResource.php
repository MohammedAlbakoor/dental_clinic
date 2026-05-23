<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NotificationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'user_id' => $this->user_id,
            'actor_id' => $this->actor_id,
            'actor_name' => $this->actor?->name,
            'type' => $this->type,
            'category' => $this->category,
            'priority' => $this->priority,
            'status' => $this->status,
            'channel' => $this->channel,
            'title' => $this->title,
            'body' => $this->body,
            'data' => $this->data ?? (object) [],
            'action_url' => $this->action_url,
            'source_type' => $this->source_type,
            'source_id' => $this->source_id,
            'scheduled_for' => $this->scheduled_for?->toISOString(),
            'delivered_at' => $this->delivered_at?->toISOString(),
            'read_at' => $this->read_at?->toISOString(),
            'dismissed_at' => $this->dismissed_at?->toISOString(),
            'expires_at' => $this->expires_at?->toISOString(),
            'push_ready' => (bool) $this->push_ready,
            'push_payload' => $this->push_payload ?? (object) [],
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
            'deleted_at' => $this->deleted_at?->toISOString(),
        ];
    }
}
