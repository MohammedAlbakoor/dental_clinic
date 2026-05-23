<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ExpenseResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'branch_id' => $this->branch_id,
            'expense_category_id' => $this->expense_category_id,
            'expense_category_code' => $this->category?->code,
            'expense_category_name' => $this->category?->name,
            'amount' => (float) $this->amount,
            'expense_date' => $this->expense_date?->toISOString(),
            'payment_method' => $this->payment_method,
            'cashbox_id' => $this->cashbox_id,
            'cashbox_uuid' => $this->cashbox?->uuid,
            'bank_account_id' => $this->bank_account_id,
            'bank_account_uuid' => $this->bankAccount?->uuid,
            'description' => $this->description,
            'attachment_file_id' => $this->attachment_file_id,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
