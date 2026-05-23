<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TreatmentPlanStageResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'treatment_plan_id' => $this->treatment_plan_id,
            'treatment_plan_uuid' => $this->plan?->uuid,
            'name' => $this->name,
            'sequence' => $this->sequence,
            'status' => $this->status,
            'planned_start_at' => $this->planned_start_at?->toISOString(),
            'planned_end_at' => $this->planned_end_at?->toISOString(),
            'completed_at' => $this->completed_at?->toISOString(),
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
