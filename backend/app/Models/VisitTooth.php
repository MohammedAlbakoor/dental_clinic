<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class VisitTooth extends Model
{
    protected $fillable = [
        'visit_id',
        'treatment_plan_item_id',
        'previous_treatment_plan_item_status',
        'dental_chart_item_id',
        'clinical_lab_case_id',
        'tooth_number',
        'surface',
        'surface_count',
        'condition_before',
        'condition_after',
        'severity',
        'material_type',
        'is_emergency_override',
        'emergency_override_reason',
        'treatment_code',
        'service_id',
        'proposed_unit_price',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'proposed_unit_price' => 'decimal:2',
            'surface_count' => 'integer',
            'is_emergency_override' => 'boolean',
        ];
    }

    public function visit(): BelongsTo
    {
        return $this->belongsTo(Visit::class);
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(ServiceCatalogItem::class, 'service_id');
    }

    public function treatmentPlanItem(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlanItem::class, 'treatment_plan_item_id');
    }

    public function dentalChartItem(): BelongsTo
    {
        return $this->belongsTo(DentalChartItem::class, 'dental_chart_item_id');
    }

    public function clinicalLabCase(): BelongsTo
    {
        return $this->belongsTo(ClinicalLabCase::class, 'clinical_lab_case_id');
    }
}
