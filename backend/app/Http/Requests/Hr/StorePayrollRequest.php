<?php

namespace App\Http\Requests\Hr;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePayrollRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'year' => ['required', 'integer', 'min:2000'],
            'month' => ['required', 'integer', 'between:1,12'],
            'payroll_date' => ['nullable', 'date'],
            'status' => ['nullable', Rule::in(config('hr.payroll_statuses'))],
            'items' => ['nullable', 'array'],
            'items.*.employee_id' => ['nullable', 'integer', 'exists:employees,id'],
            'items.*.employee_uuid' => ['nullable', 'string', 'exists:employees,uuid'],
            'items.*.advances' => ['nullable', 'numeric', 'min:0'],
            'items.*.deductions' => ['nullable', 'numeric', 'min:0'],
            'items.*.notes' => ['nullable', 'string'],
        ];
    }
}
