<?php

namespace App\Http\Requests\Visits;

use Illuminate\Foundation\Http\FormRequest;

class CompleteVisitRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'sync_version' => ['sometimes', 'integer', 'min:1'],
            'clinical_notes' => ['nullable', 'string', 'max:8000'],
            'treatment_done' => ['nullable', 'string', 'max:5000'],
        ];
    }
}
