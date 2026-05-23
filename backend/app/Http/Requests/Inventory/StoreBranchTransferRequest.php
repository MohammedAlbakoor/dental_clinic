<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;

class StoreBranchTransferRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'from_branch_id' => ['required', 'integer', 'different:to_branch_id'],
            'to_branch_id' => ['required', 'integer'],
            'quantity' => ['required', 'numeric', 'min:0.01'],
            'notes' => ['nullable', 'string'],
            'transfer_date' => ['nullable', 'date'],
        ];
    }
}
