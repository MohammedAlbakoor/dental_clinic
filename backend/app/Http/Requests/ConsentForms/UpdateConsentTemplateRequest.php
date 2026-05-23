<?php

namespace App\Http\Requests\ConsentForms;

use App\Models\ConsentTemplate;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateConsentTemplateRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        /** @var ConsentTemplate|null $template */
        $template = $this->route('consentTemplate');

        return [
            'code' => [
                'sometimes',
                'required',
                'string',
                'max:80',
                Rule::unique('consent_templates', 'code')->ignore($template?->id),
            ],
            'title' => ['sometimes', 'required', 'string', 'max:255'],
            'description' => ['nullable', 'string', 'max:1000'],
            'body' => ['sometimes', 'required', 'string'],
            'version' => ['nullable', 'string', 'max:40'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
