<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PurchaseResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'supplier_id' => $this->supplier_id,
            'supplier_uuid' => $this->supplier?->uuid,
            'supplier_name' => $this->supplier?->name,
            'branch_id' => $this->branch_id,
            'purchase_number' => $this->purchase_number,
            'supplier_invoice_number' => $this->supplier_invoice_number,
            'purchase_date' => $this->purchase_date?->toISOString(),
            'due_date' => $this->due_date?->toISOString(),
            'subtotal' => (float) $this->subtotal,
            'total_amount' => (float) $this->total,
            'discount_value' => (float) $this->discount_value,
            'tax_value' => (float) $this->tax_value,
            'total' => (float) $this->total,
            'paid_amount' => (float) $this->paid_amount,
            'remaining_amount' => (float) $this->remaining_amount,
            'status' => $this->status,
            'notes' => $this->notes,
            'items' => PurchaseItemResource::collection($this->whenLoaded('items')),
            'supplier_payments' => SupplierPaymentResource::collection($this->whenLoaded('supplierPayments')),
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
