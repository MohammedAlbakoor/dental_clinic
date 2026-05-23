<?php

namespace App\Http\Requests\ConsentForms;

use Illuminate\Foundation\Http\FormRequest;

class UpdatePatientConsentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
