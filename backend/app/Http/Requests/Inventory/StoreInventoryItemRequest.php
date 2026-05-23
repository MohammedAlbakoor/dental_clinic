<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreInventoryItemRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:255'],
            'category_id' => ['nullable', 'integer', 'exists:inventory_categories,id'],
            'category_code' => ['nullable', 'string', 'exists:inventory_categories,code'],
            'sku' => ['nullable', 'string', 'max:120', 'unique:inventory_items,sku'],
            'barcode' => ['nullable', 'string', 'max:120', 'unique:inventory_items,barcode'],
            'supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['nullable', 'string', 'exists:suppliers,uuid'],
            'unit' => ['required', 'string', 'max:80'],
            'quantity_on_hand' => ['nullable', 'numeric'],
            'minimum_quantity' => ['nullable', 'numeric', 'min:0'],
            'expiry_date' => ['nullable', 'date'],
            'purchase_price' => ['nullable', 'numeric', 'min:0'],
            'selling_price' => ['nullable', 'numeric', 'min:0'],
            'storage_location' => ['nullable', 'string', 'max:255'],
            'branch_id' => ['nullable', 'integer'],
            'status' => ['nullable', Rule::in(config('inventory.item_statuses'))],
        ];
    }
}
