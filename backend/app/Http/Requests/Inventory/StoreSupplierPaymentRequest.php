<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreSupplierPaymentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'supplier_uuid' => ['nullable', 'string', 'exists:suppliers,uuid'],
            'purchase_id' => ['nullable', 'integer', 'exists:purchases,id'],
            'purchase_uuid' => ['nullable', 'string', 'exists:purchases,uuid'],
            'branch_id' => ['nullable', 'integer'],
            'cashbox_id' => ['nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['nullable', 'string', 'exists:bank_accounts,uuid'],
            'payment_date' => ['nullable', 'date'],
            'payment_method' => ['required', Rule::in(config('accounting.payment_methods'))],
            'reference_number' => ['nullable', 'string', 'max:120', Rule::unique('supplier_payments', 'reference_number')],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'notes' => ['nullable', 'string'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $hasSupplier = $this->filled('supplier_id') || $this->filled('supplier_uuid');
            $hasPurchase = $this->filled('purchase_id') || $this->filled('purchase_uuid');
            if (! $hasSupplier && ! $hasPurchase) {
                $validator->errors()->add('supplier_id', 'A supplier or purchase is required for supplier payment.');
            }

            $hasCashbox = $this->filled('cashbox_id') || $this->filled('cashbox_uuid');
            $hasBankAccount = $this->filled('bank_account_id') || $this->filled('bank_account_uuid');
            if ($hasCashbox && $hasBankAccount) {
                $validator->errors()->add('cashbox_id', 'Select either a cashbox or a bank account, not both.');
                $validator->errors()->add('bank_account_id', 'Select either a cashbox or a bank account, not both.');
            }
        });
    }
}
