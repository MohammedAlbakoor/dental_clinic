<?php

namespace App\Http\Requests\Visits;

use Illuminate\Foundation\Http\FormRequest;

class StoreVisitStockUsageRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'inventory_item_id' => ['required_without:inventory_item_uuid', 'nullable', 'integer', 'exists:inventory_items,id'],
            'inventory_item_uuid' => ['required_without:inventory_item_id', 'nullable', 'uuid', 'exists:inventory_items,uuid'],
            'treatment_plan_item_id' => ['nullable', 'integer', 'exists:treatment_plan_items,id'],
            'treatment_plan_item_uuid' => ['nullable', 'uuid', 'exists:treatment_plan_items,uuid'],
            'quantity' => ['required', 'numeric', 'gt:0'],
            'usage_date' => ['nullable', 'date'],
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
