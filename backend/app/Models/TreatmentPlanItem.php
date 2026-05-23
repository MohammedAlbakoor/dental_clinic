<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class TreatmentPlanItem extends Model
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
        'treatment_plan_id',
        'stage_id',
        'patient_id',
        'dental_chart_item_id',
        'visit_id',
        'service_id',
        'tooth_number',
        'surface',
        'treatment_code',
        'description',
        'priority',
        'status',
        'quantity',
        'unit_price',
        'discount_value',
        'tax_value',
        'estimated_total',
        'completed_at',
        'notes',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'decimal:2',
            'unit_price' => 'decimal:2',
            'discount_value' => 'decimal:2',
            'tax_value' => 'decimal:2',
            'estimated_total' => 'decimal:2',
            'completed_at' => 'datetime',
            'sync_version' => 'integer',
        ];
    }

    public function plan(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlan::class, 'treatment_plan_id');
    }

    public function stage(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlanStage::class, 'stage_id');
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }

    public function dentalChartItem(): BelongsTo
    {
        return $this->belongsTo(DentalChartItem::class);
    }

    public function visit(): BelongsTo
    {
        return $this->belongsTo(Visit::class);
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(ServiceCatalogItem::class, 'service_id');
    }

    public function invoiceItems(): HasMany
    {
        return $this->hasMany(InvoiceItem::class, 'treatment_plan_item_id');
    }

    public function stockUsages(): HasMany
    {
        return $this->hasMany(TreatmentStockUsage::class);
    }
}
