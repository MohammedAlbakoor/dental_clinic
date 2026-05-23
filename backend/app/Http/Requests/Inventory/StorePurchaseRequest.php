<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePurchaseRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['nullable', 'string', 'exists:suppliers,uuid'],
            'branch_id' => ['nullable', 'integer'],
            'supplier_invoice_number' => ['nullable', 'string', 'max:120'],
            'purchase_date' => ['nullable', 'date'],
            'due_date' => ['nullable', 'date'],
            'discount_value' => ['nullable', 'numeric', 'min:0'],
            'tax_value' => ['nullable', 'numeric', 'min:0'],
            'paid_amount' => ['nullable', 'numeric', 'min:0'],
            'payment_method' => ['nullable', Rule::in(config('accounting.payment_methods'))],
            'cashbox_id' => ['nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['nullable', 'string', 'exists:bank_accounts,uuid'],
            'status' => ['nullable', Rule::in(config('inventory.purchase_statuses'))],
            'notes' => ['nullable', 'string'],
            'items' => ['required', 'array', 'min:1'],
            'items.*.inventory_item_id' => ['nullable', 'integer', 'exists:inventory_items,id'],
            'items.*.inventory_item_uuid' => ['nullable', 'string', 'exists:inventory_items,uuid'],
            'items.*.description' => ['required', 'string', 'max:255'],
            'items.*.quantity' => ['required', 'numeric', 'min:0.01'],
            'items.*.unit_price' => ['required', 'numeric', 'min:0'],
            'items.*.expiry_date' => ['nullable', 'date'],
        ];
    }
}
