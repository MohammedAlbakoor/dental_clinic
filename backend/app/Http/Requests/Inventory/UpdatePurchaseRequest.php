<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;

class UpdatePurchaseRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'supplier_id' => ['sometimes', 'nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['sometimes', 'nullable', 'string', 'exists:suppliers,uuid'],
            'branch_id' => ['sometimes', 'nullable', 'integer'],
            'supplier_invoice_number' => ['sometimes', 'nullable', 'string', 'max:120'],
            'purchase_date' => ['sometimes', 'date'],
            'due_date' => ['sometimes', 'nullable', 'date'],
            'discount_value' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'tax_value' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'notes' => ['sometimes', 'nullable', 'string'],
            'reason' => ['sometimes', 'nullable', 'string', 'max:500'],
            'items' => ['sometimes', 'array', 'min:1'],
            'items.*.inventory_item_id' => ['nullable', 'integer', 'exists:inventory_items,id'],
            'items.*.inventory_item_uuid' => ['nullable', 'string', 'exists:inventory_items,uuid'],
            'items.*.description' => ['required_with:items', 'string', 'max:255'],
            'items.*.quantity' => ['required_with:items', 'numeric', 'min:0.01'],
            'items.*.unit_price' => ['required_with:items', 'numeric', 'min:0'],
            'items.*.expiry_date' => ['nullable', 'date'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }
}
