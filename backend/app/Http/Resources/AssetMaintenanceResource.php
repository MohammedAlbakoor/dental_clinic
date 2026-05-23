<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AssetMaintenanceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'asset_id' => $this->asset_id,
            'asset_uuid' => $this->asset?->uuid,
            'asset_name' => $this->asset?->name,
            'scheduled_date' => $this->scheduled_date?->toISOString(),
            'completed_date' => $this->completed_date?->toISOString(),
            'cost' => (float) $this->cost,
            'status' => $this->status,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
