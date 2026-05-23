<?php

namespace App\Http\Requests\Accounting;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StorePaymentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'patient_id' => ['nullable', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['nullable', 'string', 'exists:patients,uuid'],
            'invoice_id' => ['nullable', 'integer', 'exists:invoices,id'],
            'invoice_uuid' => ['nullable', 'string', 'exists:invoices,uuid'],
            'branch_id' => ['nullable', 'integer'],
            'cashbox_id' => ['nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['nullable', 'string', 'exists:bank_accounts,uuid'],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'payment_method' => ['required', Rule::in(config('accounting.payment_methods'))],
            'payment_date' => ['nullable', 'date'],
            'reference_number' => ['nullable', 'string', 'max:120', Rule::unique('payments', 'reference_number')],
            'notes' => ['nullable', 'string'],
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
