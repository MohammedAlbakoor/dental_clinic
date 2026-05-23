<?php

namespace App\Http\Requests\Hr;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreAttendanceRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'employee_id' => ['nullable', 'integer', 'exists:employees,id'],
            'employee_uuid' => ['nullable', 'string', 'exists:employees,uuid'],
            'attendance_date' => ['required', 'date'],
            'check_in' => ['nullable', 'date'],
            'check_out' => ['nullable', 'date'],
            'status' => ['required', Rule::in(config('hr.attendance_statuses'))],
            'notes' => ['nullable', 'string'],
        ];
    }
}
