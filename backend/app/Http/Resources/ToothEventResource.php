<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ToothEventResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'tooth_number' => $this->tooth_number,
            'event_type' => $this->event_type,
            'old_value' => $this->old_value,
            'new_value' => $this->new_value,
            'visit_id' => $this->visit_id,
            'doctor_id' => $this->doctor_id,
            'amount' => $this->amount,
            'notes' => $this->notes,
            'created_by' => $this->created_by,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
