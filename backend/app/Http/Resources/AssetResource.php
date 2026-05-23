<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AssetResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $annualDepreciation = round((float) $this->purchase_price / 5, 2);
        $yearsUsed = $this->purchase_date ? max(0, (int) $this->purchase_date->diffInYears(now())) : 0;

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'branch_id' => $this->branch_id,
            'category_id' => $this->category_id,
            'category_code' => $this->category?->code,
            'category_name' => $this->category?->name,
            'name' => $this->name,
            'serial_number' => $this->serial_number,
            'purchase_date' => $this->purchase_date?->toISOString(),
            'purchase_price' => (float) $this->purchase_price,
            'supplier_id' => $this->supplier_id,
            'supplier_uuid' => $this->supplier?->uuid,
            'supplier_name' => $this->supplier?->name,
            'warranty_until' => $this->warranty_until?->toISOString(),
            'location' => $this->location,
            'status' => $this->status,
            'notes' => $this->notes,
            'annual_depreciation' => $annualDepreciation,
            'book_value' => round(max(0, (float) $this->purchase_price - ($annualDepreciation * $yearsUsed)), 2),
            'maintenance' => AssetMaintenanceResource::collection($this->whenLoaded('maintenance')),
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
