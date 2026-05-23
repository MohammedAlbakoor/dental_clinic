<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TreatmentStockUsageResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'visit_id' => $this->visit_id,
            'visit_uuid' => $this->visit?->uuid,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'treatment_plan_item_uuid' => $this->treatmentPlanItem?->uuid,
            'inventory_item_id' => $this->inventory_item_id,
            'inventory_item_uuid' => $this->inventoryItem?->uuid,
            'inventory_item_name' => $this->inventoryItem?->name,
            'inventory_item_unit' => $this->inventoryItem?->unit,
            'inventory_movement_id' => $this->inventory_movement_id,
            'inventory_movement_uuid' => $this->inventoryMovement?->uuid,
            'doctor_id' => $this->doctor_id,
            'branch_id' => $this->branch_id,
            'quantity' => (float) $this->quantity,
            'unit_cost' => (float) $this->unit_cost,
            'total_cost' => (float) $this->total_cost,
            'usage_date' => $this->usage_date?->toISOString(),
            'notes' => $this->notes,
            'created_by' => $this->created_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
