<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreStockAdjustmentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'quantity_change' => ['required', 'numeric', 'not_in:0'],
            'reason' => ['required', Rule::in(config('inventory.stock_adjustment_reasons'))],
            'notes' => ['nullable', 'string'],
            'adjustment_date' => ['nullable', 'date'],
            'branch_id' => ['nullable', 'integer'],
        ];
    }
}
