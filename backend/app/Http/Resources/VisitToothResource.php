<?php

namespace App\Http\Resources;

use App\Support\Dental\LegacyTreatmentCode;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VisitToothResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'visit_id' => $this->visit_id,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'treatment_plan_item_uuid' => $this->treatmentPlanItem?->uuid,
            'dental_chart_item_id' => $this->dental_chart_item_id,
            'dental_chart_item_uuid' => $this->dentalChartItem?->uuid,
            'dental_chart_condition_code' => $this->dentalChartItem?->condition_code,
            'dental_chart_condition_label' => $this->dentalChartItem?->condition_code === null
                ? null
                : config("dental_chart.conditions.{$this->dentalChartItem->condition_code}.label", $this->dentalChartItem->condition_code),
            'clinical_lab_case_id' => $this->clinical_lab_case_id,
            'clinical_lab_case_uuid' => $this->clinicalLabCase?->uuid,
            'tooth_number' => $this->tooth_number,
            'surface' => $this->surface,
            'surface_count' => $this->surface_count,
            'condition_before' => $this->condition_before,
            'condition_after' => $this->condition_after,
            'severity' => $this->severity,
            'material_type' => $this->material_type,
            'is_emergency_override' => (bool) $this->is_emergency_override,
            'emergency_override_reason' => $this->emergency_override_reason,
            'treatment_code' => $this->treatment_code,
            'treatment_label' => $this->service?->name ?? LegacyTreatmentCode::label($this->treatment_code),
            'service_id' => $this->service_id,
            'service_uuid' => $this->service?->uuid,
            'service_name' => $this->service?->name,
            'service_requires_lab_work' => (bool) $this->service?->requires_lab_work,
            'proposed_unit_price' => $this->proposed_unit_price === null
                ? null
                : (float) $this->proposed_unit_price,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
