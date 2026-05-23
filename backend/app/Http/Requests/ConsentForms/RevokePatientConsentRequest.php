<?php

namespace App\Http\Requests\ConsentForms;

use Illuminate\Foundation\Http\FormRequest;

class RevokePatientConsentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'revoked_at' => ['nullable', 'date'],
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
