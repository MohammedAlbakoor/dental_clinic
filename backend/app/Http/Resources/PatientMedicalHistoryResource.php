<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PatientMedicalHistoryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'chronic_diseases' => $this->chronic_diseases ?? [],
            'allergies' => $this->allergies ?? [],
            'current_medications' => $this->current_medications ?? [],
            'previous_surgeries' => $this->previous_surgeries,
            'pregnancy_status' => $this->pregnancy_status,
            'has_diabetes' => $this->has_diabetes,
            'has_hypertension' => $this->has_hypertension,
            'has_heart_disease' => $this->has_heart_disease,
            'is_smoker' => $this->is_smoker,
            'medical_notes' => $this->medical_notes,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
