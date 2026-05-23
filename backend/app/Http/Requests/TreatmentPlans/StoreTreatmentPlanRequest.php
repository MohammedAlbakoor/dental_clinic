<?php

namespace App\Http\Requests\TreatmentPlans;

use App\Http\Requests\Concerns\ResolvesDoctorUuid;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreTreatmentPlanRequest extends FormRequest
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
            'patient_uuid' => ['nullable', 'uuid', 'exists:patients,uuid'],
            'doctor_id' => ['nullable', 'integer', 'min:1'],
            'doctor_uuid' => ['nullable', 'uuid', 'exists:doctors,uuid'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'title' => ['required', 'string', 'max:180'],
            'diagnosis' => ['nullable', 'string', 'max:5000'],
            'summary' => ['nullable', 'string', 'max:5000'],
            'priority' => ['nullable', 'string', 'in:low,normal,high,urgent'],
            'status' => ['nullable', 'string', 'in:draft,proposed,approved,in_progress,completed,cancelled'],
            'approval_status' => ['nullable', 'string', 'in:draft,pending,approved,rejected,patient_approved'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'stages' => ['nullable', 'array', 'max:20'],
            'stages.*.uuid' => ['nullable', 'uuid'],
            'stages.*.name' => ['required_with:stages', 'string', 'max:160'],
            'stages.*.sequence' => ['nullable', 'integer', 'min:1', 'max:999'],
            'stages.*.status' => ['nullable', 'string', 'in:planned,in_progress,completed,cancelled'],
            'stages.*.planned_start_at' => ['nullable', 'date'],
            'stages.*.planned_end_at' => ['nullable', 'date'],
            'stages.*.notes' => ['nullable', 'string', 'max:3000'],
            'items' => ['required', 'array', 'min:1', 'max:100'],
            'items.*.uuid' => ['nullable', 'uuid'],
            'items.*.stage_uuid' => ['nullable', 'uuid'],
            'items.*.stage_sequence' => ['nullable', 'integer', 'min:1'],
            'items.*.dental_chart_item_id' => ['nullable', 'integer', 'exists:dental_chart_items,id'],
            'items.*.dental_chart_item_uuid' => ['nullable', 'uuid', 'exists:dental_chart_items,uuid'],
            'items.*.visit_id' => ['nullable', 'integer', 'exists:visits,id'],
            'items.*.visit_uuid' => ['nullable', 'uuid', 'exists:visits,uuid'],
            'items.*.service_id' => [
                'nullable',
                'integer',
                'min:1',
                Rule::exists('services', 'id')->where('is_active', true),
            ],
            'items.*.tooth_number' => ['nullable', 'string', 'max:16'],
            'items.*.surface' => ['nullable', 'string', 'max:64'],
            'items.*.treatment_code' => ['nullable', 'string', 'max:120'],
            'items.*.description' => ['nullable', 'string', 'max:500'],
            'items.*.priority' => ['nullable', 'string', 'in:low,normal,high,urgent'],
            'items.*.status' => ['nullable', 'string', 'in:planned,accepted,in_progress,completed,cancelled'],
            'items.*.quantity' => ['nullable', 'numeric', 'min:0.01', 'max:999'],
            'items.*.unit_price' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'items.*.discount_value' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'items.*.tax_value' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'items.*.notes' => ['nullable', 'string', 'max:3000'],
            'sync_version' => ['nullable', 'integer', 'min:0'],
        ];
    }
}
