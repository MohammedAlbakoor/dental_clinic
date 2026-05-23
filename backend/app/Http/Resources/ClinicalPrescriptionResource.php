<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ClinicalPrescriptionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'tooth_number' => $this->tooth_number,
            'dentition_type' => $this->dentition_type,
            'surface' => $this->surface,
            'dental_chart_item_id' => $this->dental_chart_item_id,
            'dental_chart_item_uuid' => $this->dentalChartItem?->uuid,
            'visit_id' => $this->visit_id,
            'visit_uuid' => $this->visit?->uuid,
            'treatment_plan_id' => $this->treatment_plan_id,
            'treatment_plan_uuid' => $this->treatmentPlan?->uuid,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'treatment_plan_item_uuid' => $this->treatmentPlanItem?->uuid,
            'doctor_id' => $this->doctor_id,
            'doctor_name' => $this->doctor?->name,
            'prescription_number' => $this->prescription_number,
            'diagnosis' => $this->diagnosis,
            'instructions' => $this->instructions,
            'status' => $this->status,
            'issued_at' => $this->issued_at?->toISOString(),
            'expires_at' => $this->expires_at?->toISOString(),
            'notes' => $this->notes,
            'items' => ClinicalPrescriptionItemResource::collection($this->whenLoaded('items')),
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
