<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VisitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'patient_status' => $this->patient?->status,
            'doctor_id' => $this->doctor_id,
            'doctor_uuid' => $this->doctor?->uuid,
            'doctor_name' => $this->doctor?->name,
            'appointment_id' => $this->appointment_id,
            'appointment_uuid' => $this->appointment?->uuid,
            'branch_id' => $this->branch_id,
            'branch_name' => $this->branch?->name,
            'visit_date' => $this->visit_date?->toISOString(),
            'chief_complaint' => $this->chief_complaint,
            'diagnosis' => $this->diagnosis,
            'treatment_done' => $this->treatment_done,
            'clinical_notes' => $this->clinical_notes,
            'next_visit_recommendation' => $this->next_visit_recommendation,
            'status' => $this->status,
            'sync_version' => $this->sync_version,
            'teeth' => VisitToothResource::collection($this->whenLoaded('teeth')),
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
