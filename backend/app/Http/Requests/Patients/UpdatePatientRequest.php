<?php

namespace App\Http\Requests\Patients;

use App\Enums\PatientGender;
use App\Enums\PatientStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdatePatientRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $patientId = $this->route('patient')?->id;

        return [
            'clinic_id' => ['nullable', 'integer', 'min:1'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'file_number' => ['sometimes', 'required', 'string', 'max:80', Rule::unique('patients', 'file_number')->ignore($patientId)],
            'full_name' => ['sometimes', 'required', 'string', 'max:255'],
            'phone' => ['sometimes', 'required', 'string', 'max:32'],
            'whatsapp' => ['nullable', 'string', 'max:32'],
            'email' => ['nullable', 'email:rfc', 'max:255'],
            'gender' => ['nullable', Rule::in(PatientGender::values())],
            'birth_date' => ['nullable', 'date', 'before_or_equal:today'],
            'address' => ['nullable', 'string', 'max:2000'],
            'city' => ['nullable', 'string', 'max:120'],
            'occupation' => ['nullable', 'string', 'max:120'],
            'marital_status' => ['nullable', 'string', 'max:80'],
            'referral_source' => ['nullable', 'string', 'max:120'],
            'avatar_file_id' => ['nullable', 'integer', 'min:1'],
            'status' => ['sometimes', Rule::in(PatientStatus::values())],
            'notes' => ['nullable', 'string', 'max:5000'],
            'tag_ids' => ['sometimes', 'array'],
            'tag_ids.*' => ['integer', 'exists:patient_tags,id'],
            'medical_history' => ['sometimes', 'array'],
            ...$this->medicalHistoryRules('medical_history.'),
        ];
    }

    private function medicalHistoryRules(string $prefix): array
    {
        return [
            "{$prefix}chronic_diseases" => ['nullable', 'array'],
            "{$prefix}chronic_diseases.*" => ['string', 'max:255'],
            "{$prefix}allergies" => ['nullable', 'array'],
            "{$prefix}allergies.*" => ['string', 'max:255'],
            "{$prefix}current_medications" => ['nullable', 'array'],
            "{$prefix}current_medications.*" => ['string', 'max:255'],
            "{$prefix}previous_surgeries" => ['nullable', 'string', 'max:2000'],
            "{$prefix}pregnancy_status" => ['nullable', 'string', 'max:120'],
            "{$prefix}has_diabetes" => ['sometimes', 'boolean'],
            "{$prefix}has_hypertension" => ['sometimes', 'boolean'],
            "{$prefix}has_heart_disease" => ['sometimes', 'boolean'],
            "{$prefix}is_smoker" => ['sometimes', 'boolean'],
            "{$prefix}medical_notes" => ['nullable', 'string', 'max:5000'],
        ];
    }
}
