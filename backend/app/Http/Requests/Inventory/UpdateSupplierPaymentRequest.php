<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateSupplierPaymentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'payment_date' => ['sometimes', 'date'],
            'reference_number' => ['sometimes', 'nullable', 'string', 'max:120', Rule::unique('supplier_payments', 'reference_number')->ignore($this->route('supplierPayment')?->id)],
            'notes' => ['sometimes', 'nullable', 'string'],
            'reason' => ['sometimes', 'nullable', 'string', 'max:500'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }
}
