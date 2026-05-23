<?php

namespace App\Http\Resources;

use App\Support\Dental\LegacyTreatmentCode;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Collection;

class TreatmentPlanItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $invoiceItems = $this->whenLoaded('invoiceItems');

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'treatment_plan_id' => $this->treatment_plan_id,
            'treatment_plan_uuid' => $this->plan?->uuid,
            'stage_id' => $this->stage_id,
            'stage_uuid' => $this->stage?->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'dental_chart_item_id' => $this->dental_chart_item_id,
            'dental_chart_item_uuid' => $this->dentalChartItem?->uuid,
            'dental_chart_condition_code' => $this->dentalChartItem?->condition_code,
            'dental_chart_condition_label' => $this->dentalChartItem?->condition_code === null
                ? null
                : config("dental_chart.conditions.{$this->dentalChartItem->condition_code}.label", $this->dentalChartItem->condition_code),
            'dental_chart_severity' => $this->dentalChartItem?->severity,
            'dental_chart_status' => $this->dentalChartItem?->status,
            'visit_id' => $this->visit_id,
            'visit_uuid' => $this->visit?->uuid,
            'visit_status' => $this->visit?->status,
            'service_id' => $this->service_id,
            'service_uuid' => $this->service?->uuid,
            'service_code' => $this->service?->code,
            'service_name' => $this->service?->name,
            'service_default_unit_price' => $this->service?->default_unit_price === null
                ? null
                : (float) $this->service->default_unit_price,
            'tooth_number' => $this->tooth_number,
            'surface' => $this->surface,
            'treatment_code' => $this->treatment_code,
            'treatment_label' => $this->service?->name ?? LegacyTreatmentCode::label($this->treatment_code),
            'description' => $this->description,
            'priority' => $this->priority,
            'status' => $this->status,
            'quantity' => (float) $this->quantity,
            'unit_price' => (float) $this->unit_price,
            'discount_value' => (float) $this->discount_value,
            'tax_value' => (float) $this->tax_value,
            'estimated_total' => (float) $this->estimated_total,
            'invoiced_total' => $invoiceItems instanceof Collection
                ? round((float) $invoiceItems->sum('total'), 2)
                : 0,
            'invoice_count' => $invoiceItems instanceof Collection
                ? $invoiceItems->count()
                : 0,
            'completed_at' => $this->completed_at?->toISOString(),
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
