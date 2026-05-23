<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DentalChartItemSurfaceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $conditionCode = $this->condition_code;
        $condition = $conditionCode ? config("dental_chart.conditions.{$conditionCode}", []) : [];

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'surface' => $this->surface,
            'condition_code' => $conditionCode,
            'condition_label' => $condition['label'] ?? $conditionCode,
            'status' => $this->status,
            'severity' => $this->severity,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
