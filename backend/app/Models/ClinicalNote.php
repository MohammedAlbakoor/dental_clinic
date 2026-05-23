<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClinicalNote extends Model
{
    use HasUuids, SoftDeletes;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    protected $fillable = [
        'patient_id',
        'tooth_number',
        'dentition_type',
        'surface',
        'dental_chart_item_id',
        'visit_id',
        'treatment_plan_id',
        'treatment_plan_item_id',
        'note_type',
        'title',
        'body',
        'visibility',
        'created_by',
        'updated_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'sync_version' => 'integer',
        ];
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }

    public function visit(): BelongsTo
    {
        return $this->belongsTo(Visit::class);
    }

    public function dentalChartItem(): BelongsTo
    {
        return $this->belongsTo(DentalChartItem::class);
    }

    public function treatmentPlan(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlan::class);
    }

    public function treatmentPlanItem(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlanItem::class);
    }
}
