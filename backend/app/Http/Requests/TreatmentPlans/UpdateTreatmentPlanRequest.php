<?php

namespace App\Http\Requests\TreatmentPlans;

class UpdateTreatmentPlanRequest extends StoreTreatmentPlanRequest
{
    public function rules(): array
    {
        $rules = parent::rules();
        $rules['title'] = ['sometimes', 'required', 'string', 'max:180'];
        $rules['items'] = ['sometimes', 'array', 'min:1', 'max:100'];

        return $rules;
    }
}
