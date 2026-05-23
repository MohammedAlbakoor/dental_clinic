<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AppointmentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'clinic_id' => $this->clinic_id,
            'branch_id' => $this->branch_id,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'patient_phone' => $this->patient?->phone,
            'patient_status' => $this->patient?->status,
            'doctor_id' => $this->doctor_id,
            'doctor_uuid' => $this->doctor?->uuid,
            'doctor_name' => $this->doctor?->name,
            'chair_id' => $this->chair_id,
            'chair_name' => $this->chair_id ? 'Chair '.$this->chair_id : null,
            'visit_id' => $this->visit_id,
            'branch_name' => $this->branch?->name,
            'title' => $this->title,
            'appointment_type' => $this->appointment_type,
            'start_at' => $this->start_at?->toISOString(),
            'end_at' => $this->end_at?->toISOString(),
            'status' => $this->status,
            'confirmation_status' => $this->confirmation_status,
            'color' => $this->color ?? config("appointments.status_colors.{$this->status}", '#2563eb'),
            'notes' => $this->notes,
            'internal_notes' => $this->internal_notes,
            'reminder_at' => $this->reminder_at?->toISOString(),
            'is_waiting_list' => (bool) $this->is_waiting_list,
            'is_emergency' => (bool) $this->is_emergency,
            'repeat_rule' => $this->repeat_rule,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
