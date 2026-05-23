<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ScheduledReportResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'name' => $this->name,
            'report' => $this->report,
            'format' => $this->format,
            'enabled' => (bool) $this->enabled,
            'frequency' => $this->frequency,
            'time_of_day' => $this->time_of_day,
            'timezone' => $this->timezone,
            'filters' => $this->filters ?? (object) [],
            'recipients' => $this->recipients ?? [],
            'next_run_at' => $this->next_run_at?->toISOString(),
            'last_run_at' => $this->last_run_at?->toISOString(),
            'last_export_uuid' => $this->lastExport?->uuid,
            'created_by_name' => $this->creator?->name,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
