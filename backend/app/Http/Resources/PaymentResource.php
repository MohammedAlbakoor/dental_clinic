<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'invoice_id' => $this->invoice_id,
            'invoice_uuid' => $this->invoice?->uuid,
            'invoice_number' => $this->invoice?->invoice_number,
            'invoice_total' => $this->invoice ? (float) $this->invoice->total : null,
            'invoice_paid_amount' => $this->invoice ? (float) $this->invoice->paid_amount : null,
            'invoice_remaining_amount' => $this->invoice ? (float) $this->invoice->remaining_amount : null,
            'invoice_status' => $this->invoice?->status,
            'refunded_payment_id' => $this->refunded_payment_id,
            'refunded_payment_uuid' => $this->refundedPayment?->uuid,
            'branch_id' => $this->branch_id,
            'cashbox_id' => $this->cashbox_id,
            'cashbox_uuid' => $this->cashbox?->uuid,
            'bank_account_id' => $this->bank_account_id,
            'bank_account_uuid' => $this->bankAccount?->uuid,
            'amount' => (float) $this->amount,
            'is_refund' => (bool) $this->is_refund,
            'payment_method' => $this->payment_method,
            'payment_date' => $this->payment_date?->toISOString(),
            'reference_number' => $this->reference_number,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
