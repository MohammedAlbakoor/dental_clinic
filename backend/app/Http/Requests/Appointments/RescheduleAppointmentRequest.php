<?php

namespace App\Http\Requests\Appointments;

use App\Http\Requests\Concerns\ResolvesDoctorUuid;
use Illuminate\Foundation\Http\FormRequest;

class RescheduleAppointmentRequest extends FormRequest
{
    use ResolvesDoctorUuid;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'start_at' => ['required', 'date'],
            'end_at' => ['required', 'date', 'after:start_at'],
            'doctor_id' => ['sometimes', 'integer', 'min:1'],
            'doctor_uuid' => ['sometimes', 'uuid', 'exists:doctors,uuid'],
            'chair_id' => ['nullable', 'integer', 'min:1'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'patient_status_override' => ['sometimes', 'boolean'],
            'patient_status_override_reason' => ['nullable', 'string', 'max:2000'],
            'sync_version' => ['sometimes', 'integer', 'min:1'],
        ];
    }
}
