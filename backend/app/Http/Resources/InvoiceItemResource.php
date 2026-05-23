<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InvoiceItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'invoice_id' => $this->invoice_id,
            'invoice_uuid' => $this->invoice?->uuid,
            'service_id' => $this->service_id,
            'service_uuid' => $this->service?->uuid,
            'service_code' => $this->service?->code,
            'service_name' => $this->service?->name,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'visit_id' => $this->visit_id,
            'visit_uuid' => $this->visit?->uuid,
            'clinical_lab_case_id' => $this->clinical_lab_case_id,
            'clinical_lab_case_uuid' => $this->clinicalLabCase?->uuid,
            'has_lab_work' => (bool) ($this->clinical_lab_case_id || $this->service?->requires_lab_work),
            'tooth_number' => $this->tooth_number,
            'surface' => $this->surface,
            'description' => $this->description,
            'quantity' => (float) $this->quantity,
            'unit_price' => (float) $this->unit_price,
            'catalog_unit_price' => $this->catalog_unit_price === null
                ? null
                : (float) $this->catalog_unit_price,
            'price_override_reason' => $this->price_override_reason,
            'discount_value' => (float) $this->discount_value,
            'tax_value' => (float) $this->tax_value,
            'total' => (float) $this->total,
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
