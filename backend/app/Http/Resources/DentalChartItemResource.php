<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DentalChartItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $condition = config("dental_chart.conditions.{$this->condition_code}", []);

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_uuid' => $this->patient?->uuid,
            'patient_id' => $this->patient_id,
            'tooth_number' => $this->tooth_number,
            'dentition_type' => $this->dentition_type,
            'surface' => $this->surface,
            'condition_code' => $this->condition_code,
            'condition_label' => $condition['label'] ?? $this->condition_code,
            'condition_group' => $condition['group'] ?? 'treatment_needed',
            'status' => $this->status,
            'severity' => $this->severity,
            'color' => $this->color,
            'notes' => $this->notes,
            'surfaces' => DentalChartItemSurfaceResource::collection($this->whenLoaded('surfaces')),
            'visit_id' => $this->visit_id,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'doctor_id' => $this->doctor_id,
            'doctor_name' => $this->doctor?->name,
            'linked_counts' => [
                'attachments' => $this->whenCounted('attachments'),
                'lab_cases' => $this->whenCounted('labCases'),
                'prescriptions' => $this->whenCounted('prescriptions'),
                'notes' => $this->whenCounted('clinicalNotes'),
            ],
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
