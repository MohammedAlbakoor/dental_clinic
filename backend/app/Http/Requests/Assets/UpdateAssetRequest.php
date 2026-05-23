<?php

namespace App\Http\Requests\Assets;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateAssetRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'branch_id' => ['nullable', 'integer'],
            'category_id' => ['nullable', 'integer', 'exists:asset_categories,id'],
            'category_code' => ['nullable', 'string', 'exists:asset_categories,code'],
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'serial_number' => ['nullable', 'string', 'max:255'],
            'purchase_date' => ['nullable', 'date'],
            'purchase_price' => ['nullable', 'numeric', 'min:0'],
            'supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['nullable', 'string', 'exists:suppliers,uuid'],
            'warranty_until' => ['nullable', 'date'],
            'location' => ['nullable', 'string', 'max:255'],
            'status' => ['nullable', Rule::in(config('assets.statuses'))],
            'notes' => ['nullable', 'string'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }
}
