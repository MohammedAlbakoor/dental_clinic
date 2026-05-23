<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BackupScheduleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'name' => $this->name,
            'enabled' => (bool) $this->enabled,
            'frequency' => $this->frequency,
            'time_of_day' => $this->time_of_day,
            'timezone' => $this->timezone,
            'target_disk' => $this->target_disk,
            'cloud_enabled' => (bool) $this->cloud_enabled,
            'cloud_disk' => $this->cloud_disk,
            'include_attachments' => (bool) $this->include_attachments,
            'retention_days' => (int) $this->retention_days,
            'next_run_at' => $this->next_run_at?->toISOString(),
            'last_run_at' => $this->last_run_at?->toISOString(),
            'last_backup_uuid' => $this->lastBackup?->uuid,
            'metadata' => $this->metadata ?? (object) [],
            'created_by_uuid' => $this->creator?->uuid,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
