<?php

namespace App\Http\Requests\Hr;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreDoctorRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'user_id' => ['nullable', 'integer', 'exists:users,id'],
            'name' => ['required', 'string', 'max:255'],
            'specialty' => ['nullable', 'string', 'max:255'],
            'phone' => ['nullable', 'string', 'max:80'],
            'email' => ['nullable', 'email', 'max:255'],
            'color' => ['nullable', 'string', 'max:32'],
            'commission_type' => ['nullable', Rule::in(config('hr.commission_types'))],
            'commission_value' => ['nullable', 'numeric', 'min:0'],
            'status' => ['nullable', Rule::in(config('hr.statuses'))],
        ];
    }
}
