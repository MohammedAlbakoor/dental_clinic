<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BackupRunResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'type' => $this->type,
            'status' => $this->status,
            'source_backup_uuid' => $this->sourceBackup?->uuid,
            'storage_disk' => $this->storage_disk,
            'storage_path' => $this->storage_path,
            'filename' => $this->filename,
            'format' => $this->format,
            'checksum' => $this->checksum,
            'size_bytes' => (int) $this->size_bytes,
            'include_attachments' => (bool) $this->include_attachments,
            'cloud_enabled' => (bool) $this->cloud_enabled,
            'cloud_disk' => $this->cloud_disk,
            'cloud_path' => $this->cloud_path,
            'validation_status' => $this->validation_status,
            'validation_report' => $this->validation_report ?? (object) [],
            'metadata' => $this->metadata ?? (object) [],
            'error_message' => $this->error_message,
            'restore_mode' => $this->restore_mode,
            'requested_by_uuid' => $this->requester?->uuid,
            'requested_by_name' => $this->requester?->name,
            'started_at' => $this->started_at?->toISOString(),
            'completed_at' => $this->completed_at?->toISOString(),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
