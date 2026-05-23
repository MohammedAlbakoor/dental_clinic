<?php

namespace App\Http\Requests\Inventory;

use App\Models\InventoryItem;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateInventoryItemRequest extends FormRequest
{
    public function rules(): array
    {
        /** @var InventoryItem|null $item */
        $item = $this->route('inventory_item');

        return [
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'category_id' => ['nullable', 'integer', 'exists:inventory_categories,id'],
            'category_code' => ['nullable', 'string', 'exists:inventory_categories,code'],
            'sku' => ['nullable', 'string', 'max:120', Rule::unique('inventory_items', 'sku')->ignore($item?->id)],
            'barcode' => ['nullable', 'string', 'max:120', Rule::unique('inventory_items', 'barcode')->ignore($item?->id)],
            'supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['nullable', 'string', 'exists:suppliers,uuid'],
            'unit' => ['sometimes', 'required', 'string', 'max:80'],
            'minimum_quantity' => ['nullable', 'numeric', 'min:0'],
            'expiry_date' => ['nullable', 'date'],
            'purchase_price' => ['nullable', 'numeric', 'min:0'],
            'selling_price' => ['nullable', 'numeric', 'min:0'],
            'storage_location' => ['nullable', 'string', 'max:255'],
            'branch_id' => ['nullable', 'integer'],
            'status' => ['nullable', Rule::in(config('inventory.item_statuses'))],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }
}
