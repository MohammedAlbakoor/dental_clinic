<?php

namespace App\Http\Requests\TreatmentPlans;

use Illuminate\Foundation\Http\FormRequest;

class CompleteTreatmentPlanItemRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'visit_id' => ['nullable', 'integer', 'exists:visits,id'],
            'visit_uuid' => ['nullable', 'uuid', 'exists:visits,uuid'],
            'notes' => ['nullable', 'string', 'max:3000'],
            'sync_version' => ['nullable', 'integer', 'min:0'],
        ];
    }
}
