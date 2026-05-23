<?php

namespace App\Http\Requests\Visits;

use App\Http\Requests\Concerns\ResolvesDoctorUuid;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateVisitRequest extends FormRequest
{
    use ResolvesDoctorUuid;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'patient_id' => ['nullable', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['nullable', 'string', 'exists:patients,uuid'],
            'doctor_id' => ['sometimes', 'integer', 'min:1'],
            'doctor_uuid' => ['sometimes', 'uuid', 'exists:doctors,uuid'],
            'appointment_id' => ['nullable', 'integer', 'exists:appointments,id'],
            'appointment_uuid' => ['nullable', 'string', 'exists:appointments,uuid'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'visit_date' => ['sometimes', 'date'],
            'chief_complaint' => ['nullable', 'string', 'max:5000'],
            'diagnosis' => ['nullable', 'string', 'max:5000'],
            'treatment_done' => ['nullable', 'string', 'max:5000'],
            'clinical_notes' => ['nullable', 'string', 'max:8000'],
            'next_visit_recommendation' => ['nullable', 'string', 'max:5000'],
            'status' => ['sometimes', Rule::in(config('visits.statuses'))],
            'patient_status_override' => ['sometimes', 'boolean'],
            'patient_status_override_reason' => ['nullable', 'string', 'max:2000'],
            'sync_version' => ['sometimes', 'integer', 'min:1'],
            'teeth' => ['sometimes', 'array'],
            'teeth.*.tooth_number' => ['required_with:teeth', 'string', 'max:8'],
            'teeth.*.treatment_plan_item_id' => ['nullable', 'integer', 'exists:treatment_plan_items,id'],
            'teeth.*.dental_chart_item_id' => ['nullable', 'integer', 'exists:dental_chart_items,id'],
            'teeth.*.clinical_lab_case_id' => ['nullable', 'integer', 'exists:clinical_lab_cases,id'],
            'teeth.*.clinical_lab_case_uuid' => ['nullable', 'uuid', 'exists:clinical_lab_cases,uuid'],
            'teeth.*.surface' => ['nullable', Rule::in(config('dental_chart.surfaces'))],
            'teeth.*.surface_count' => ['nullable', 'integer', 'min:1', 'max:6'],
            'teeth.*.condition_before' => ['nullable', 'string', 'max:120'],
            'teeth.*.condition_after' => ['nullable', 'string', 'max:120'],
            'teeth.*.severity' => ['nullable', Rule::in(config('dental_chart.severities'))],
            'teeth.*.material_type' => ['nullable', 'string', 'max:120'],
            'teeth.*.is_emergency_override' => ['sometimes', 'boolean'],
            'teeth.*.emergency_override_reason' => ['nullable', 'string', 'max:2000'],
            'teeth.*.treatment_code' => ['nullable', 'string', 'max:120'],
            'teeth.*.service_id' => ['nullable', 'integer', 'exists:services,id'],
            'teeth.*.proposed_unit_price' => ['nullable', 'numeric', 'min:0'],
            'teeth.*.notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
