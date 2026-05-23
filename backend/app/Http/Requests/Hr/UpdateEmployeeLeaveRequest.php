<?php

namespace App\Http\Requests\Hr;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateEmployeeLeaveRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'employee_id' => ['sometimes', 'nullable', 'integer', 'exists:employees,id'],
            'employee_uuid' => ['sometimes', 'nullable', 'string', 'exists:employees,uuid'],
            'start_date' => ['sometimes', 'date'],
            'end_date' => ['sometimes', 'date', 'after_or_equal:start_date'],
            'type' => ['sometimes', Rule::in(config('hr.leave_types'))],
            'status' => ['sometimes', Rule::in(config('hr.leave_statuses'))],
            'notes' => ['nullable', 'string'],
        ];
    }
}
