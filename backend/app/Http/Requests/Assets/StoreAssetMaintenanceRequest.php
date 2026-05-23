<?php

namespace App\Http\Requests\Assets;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreAssetMaintenanceRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'scheduled_date' => ['required', 'date'],
            'completed_date' => ['nullable', 'date'],
            'cost' => ['nullable', 'numeric', 'min:0'],
            'status' => ['nullable', Rule::in(config('assets.maintenance_statuses'))],
            'notes' => ['nullable', 'string'],
        ];
    }
}
