<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ServicePricingRuleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'service_id' => $this->service_id,
            'tooth_type' => $this->tooth_type,
            'surface_count' => $this->surface_count,
            'severity' => $this->severity,
            'doctor_id' => $this->doctor_id,
            'branch_id' => $this->branch_id,
            'material_type' => $this->material_type,
            'unit_price' => (float) $this->unit_price,
            'currency' => $this->currency ?? 'SAR',
            'priority' => (int) $this->priority,
            'is_active' => (bool) $this->is_active,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
