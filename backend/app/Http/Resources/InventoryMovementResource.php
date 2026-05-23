<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InventoryMovementResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'inventory_item_id' => $this->inventory_item_id,
            'inventory_item_uuid' => $this->inventoryItem?->uuid,
            'inventory_item_name' => $this->inventoryItem?->name,
            'branch_id' => $this->branch_id,
            'type' => $this->type,
            'quantity' => (float) $this->quantity,
            'balance_after' => (float) $this->balance_after,
            'unit_cost' => (float) $this->unit_cost,
            'reference_type' => $this->reference_type,
            'reference_id' => $this->reference_id,
            'notes' => $this->notes,
            'occurred_at' => $this->occurred_at?->toISOString(),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
