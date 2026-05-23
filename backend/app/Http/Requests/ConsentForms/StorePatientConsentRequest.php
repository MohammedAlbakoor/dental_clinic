<?php

namespace App\Http\Requests\ConsentForms;

use Illuminate\Foundation\Http\FormRequest;

class StorePatientConsentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'template_uuid' => ['required', 'string', 'exists:consent_templates,uuid'],
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
