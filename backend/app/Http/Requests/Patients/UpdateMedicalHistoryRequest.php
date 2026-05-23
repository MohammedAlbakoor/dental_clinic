<?php

namespace App\Http\Requests\Patients;

use Illuminate\Foundation\Http\FormRequest;

class UpdateMedicalHistoryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'chronic_diseases' => ['nullable', 'array'],
            'chronic_diseases.*' => ['string', 'max:255'],
            'allergies' => ['nullable', 'array'],
            'allergies.*' => ['string', 'max:255'],
            'current_medications' => ['nullable', 'array'],
            'current_medications.*' => ['string', 'max:255'],
            'previous_surgeries' => ['nullable', 'string', 'max:2000'],
            'pregnancy_status' => ['nullable', 'string', 'max:120'],
            'has_diabetes' => ['sometimes', 'boolean'],
            'has_hypertension' => ['sometimes', 'boolean'],
            'has_heart_disease' => ['sometimes', 'boolean'],
            'is_smoker' => ['sometimes', 'boolean'],
            'medical_notes' => ['nullable', 'string', 'max:5000'],
        ];
    }
}
