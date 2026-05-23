<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SupplierPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'supplier_id' => $this->supplier_id,
            'supplier_uuid' => $this->supplier?->uuid,
            'supplier_name' => $this->supplier?->name,
            'purchase_id' => $this->purchase_id,
            'purchase_uuid' => $this->purchase?->uuid,
            'purchase_number' => $this->purchase?->purchase_number,
            'branch_id' => $this->branch_id,
            'cashbox_id' => $this->cashbox_id,
            'cashbox_uuid' => $this->cashbox?->uuid,
            'bank_account_id' => $this->bank_account_id,
            'bank_account_uuid' => $this->bankAccount?->uuid,
            'payment_date' => $this->payment_date?->toISOString(),
            'payment_method' => $this->payment_method,
            'reference_number' => $this->reference_number,
            'amount' => (float) $this->amount,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'deleted_by' => $this->deleted_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
