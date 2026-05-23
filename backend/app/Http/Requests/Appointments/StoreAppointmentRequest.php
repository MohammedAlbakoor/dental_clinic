<?php

namespace App\Http\Requests\Appointments;

use App\Http\Requests\Concerns\ResolvesDoctorUuid;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreAppointmentRequest extends FormRequest
{
    use ResolvesDoctorUuid;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'clinic_id' => ['nullable', 'integer', 'min:1'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'patient_id' => ['nullable', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['nullable', 'string', 'exists:patients,uuid'],
            'doctor_id' => ['required_without:doctor_uuid', 'integer', 'min:1'],
            'doctor_uuid' => ['required_without:doctor_id', 'uuid', 'exists:doctors,uuid'],
            'chair_id' => ['nullable', 'integer', 'min:1'],
            'visit_id' => ['nullable', 'integer', 'min:1'],
            'title' => ['required', 'string', 'max:255'],
            'appointment_type' => ['sometimes', Rule::in(config('appointments.appointment_types'))],
            'start_at' => ['required', 'date'],
            'end_at' => ['required', 'date', 'after:start_at'],
            'status' => ['sometimes', Rule::in(config('appointments.statuses'))],
            'confirmation_status' => ['sometimes', Rule::in(config('appointments.confirmation_statuses'))],
            'color' => ['nullable', 'string', 'max:24'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'internal_notes' => ['nullable', 'string', 'max:5000'],
            'reminder_at' => ['nullable', 'date'],
            'is_waiting_list' => ['sometimes', 'boolean'],
            'is_emergency' => ['sometimes', 'boolean'],
            'repeat_rule' => ['nullable', 'string', 'max:255'],
            'patient_status_override' => ['sometimes', 'boolean'],
            'patient_status_override_reason' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
