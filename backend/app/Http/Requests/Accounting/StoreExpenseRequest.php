<?php

namespace App\Http\Requests\Accounting;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreExpenseRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'branch_id' => ['nullable', 'integer'],
            'expense_category_id' => ['nullable', 'integer', 'exists:expense_categories,id'],
            'expense_category_code' => ['nullable', 'string', 'exists:expense_categories,code'],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'expense_date' => ['nullable', 'date'],
            'payment_method' => ['required', Rule::in(config('accounting.payment_methods'))],
            'cashbox_id' => ['nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['nullable', 'string', 'exists:bank_accounts,uuid'],
            'description' => ['required', 'string'],
            'attachment_file_id' => ['nullable', 'integer'],
        ];
    }
}
