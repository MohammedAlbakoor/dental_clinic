<?php

namespace App\Http\Requests\Accounting;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class UpdatePaymentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'patient_id' => ['sometimes', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['sometimes', 'string', 'exists:patients,uuid'],
            'invoice_id' => ['sometimes', 'nullable', 'integer', 'exists:invoices,id'],
            'invoice_uuid' => ['sometimes', 'nullable', 'string', 'exists:invoices,uuid'],
            'branch_id' => ['sometimes', 'nullable', 'integer'],
            'cashbox_id' => ['sometimes', 'nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['sometimes', 'nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['sometimes', 'nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['sometimes', 'nullable', 'string', 'exists:bank_accounts,uuid'],
            'amount' => ['sometimes', 'numeric', 'min:0.01'],
            'payment_method' => ['sometimes', Rule::in(config('accounting.payment_methods'))],
            'payment_date' => ['sometimes', 'date'],
            'reference_number' => ['sometimes', 'nullable', 'string', 'max:120', Rule::unique('payments', 'reference_number')->ignore($this->route('payment')?->id)],
            'notes' => ['sometimes', 'nullable', 'string'],
            'reason' => ['sometimes', 'nullable', 'string', 'max:500'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $hasCashbox = $this->filled('cashbox_id') || $this->filled('cashbox_uuid');
            $hasBankAccount = $this->filled('bank_account_id') || $this->filled('bank_account_uuid');

            if ($hasCashbox && $hasBankAccount) {
                $validator->errors()->add('cashbox_id', 'Select either a cashbox or a bank account, not both.');
                $validator->errors()->add('bank_account_id', 'Select either a cashbox or a bank account, not both.');
            }
        });
    }
}
