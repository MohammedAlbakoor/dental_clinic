<?php

namespace App\Http\Requests\Hr;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreEmployeeLeaveRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'employee_id' => ['nullable', 'integer', 'exists:employees,id'],
            'employee_uuid' => ['nullable', 'string', 'exists:employees,uuid'],
            'start_date' => ['required', 'date'],
            'end_date' => ['required', 'date', 'after_or_equal:start_date'],
            'type' => ['required', Rule::in(config('hr.leave_types'))],
            'status' => ['sometimes', Rule::in(config('hr.leave_statuses'))],
            'notes' => ['nullable', 'string'],
        ];
    }
}
