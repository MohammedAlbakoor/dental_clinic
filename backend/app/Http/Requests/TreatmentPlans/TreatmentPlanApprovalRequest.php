<?php

namespace App\Http\Requests\TreatmentPlans;

use Illuminate\Foundation\Http\FormRequest;

class TreatmentPlanApprovalRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'note' => ['nullable', 'string', 'max:3000'],
            'sync_version' => ['nullable', 'integer', 'min:0'],
        ];
    }
}
