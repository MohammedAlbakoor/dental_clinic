<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReportExportResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'export_id' => $this->uuid,
            'report' => $this->report,
            'format' => $this->format,
            'status' => $this->status,
            'filters' => $this->filters ?? (object) [],
            'storage_disk' => $this->storage_disk,
            'storage_path' => $this->storage_path,
            'filename' => $this->filename,
            'mime_type' => $this->mime_type,
            'size_bytes' => (int) $this->size_bytes,
            'metadata' => $this->metadata ?? (object) [],
            'error_message' => $this->error_message,
            'requested_by_name' => $this->requester?->name,
            'started_at' => $this->started_at?->toISOString(),
            'completed_at' => $this->completed_at?->toISOString(),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
