<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ServiceCatalogItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'code' => $this->code,
            'name' => $this->name,
            'category' => $this->category,
            'description' => $this->description,
            'default_unit_price' => (float) $this->default_unit_price,
            'currency' => $this->currency ?? 'SAR',
            'default_duration_minutes' => $this->default_duration_minutes,
            'tooth_type' => $this->tooth_type,
            'surface_count' => $this->surface_count,
            'severity' => $this->severity,
            'price_editable' => (bool) $this->price_editable,
            'requires_lab_work' => (bool) $this->requires_lab_work,
            'taxable' => (bool) $this->taxable,
            'is_active' => (bool) $this->is_active,
            'sort_order' => (int) $this->sort_order,
            'pricing_rules' => ServicePricingRuleResource::collection($this->whenLoaded('pricingRules')),
            'sync_version' => (int) $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
