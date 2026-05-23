<?php

namespace App\Http\Requests\ConsentForms;

use Illuminate\Foundation\Http\FormRequest;

class RecordConsentSignatureRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'signed_at' => ['nullable', 'date'],
            'signer_name' => ['required', 'string', 'max:255'],
            'signature_payload' => ['required', 'array'],
            'signature_payload.strokes' => ['required', 'array', 'min:1'],
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
