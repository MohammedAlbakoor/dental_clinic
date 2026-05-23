<?php

namespace App\Http\Requests\DentalChart;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateDentalChartItemRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'tooth_number' => ['sometimes', 'required', 'string', 'max:8'],
            'dentition_type' => ['sometimes', 'required', Rule::in(config('dental_chart.dentitions'))],
            'surface' => ['nullable', Rule::in(config('dental_chart.surfaces'))],
            'condition_code' => ['sometimes', 'required', Rule::in(array_keys(config('dental_chart.conditions')))],
            'status' => ['sometimes', Rule::in(config('dental_chart.statuses'))],
            'severity' => ['sometimes', Rule::in(config('dental_chart.severities'))],
            'color' => ['nullable', 'string', 'max:24'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'visit_id' => ['nullable', 'integer', 'min:1'],
            'treatment_plan_item_id' => ['nullable', 'integer', 'min:1'],
            'doctor_id' => ['nullable', 'integer', 'min:1'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
            'surfaces' => ['nullable', 'array'],
            'surfaces.*.surface' => ['required_with:surfaces', Rule::in(config('dental_chart.surfaces'))],
            'surfaces.*.condition_code' => ['nullable', Rule::in(array_keys(config('dental_chart.conditions')))],
            'surfaces.*.status' => ['nullable', Rule::in(config('dental_chart.statuses'))],
            'surfaces.*.severity' => ['nullable', Rule::in(config('dental_chart.severities'))],
            'surfaces.*.notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
