<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClinicalLabCase extends Model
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
        'doctor_id',
        'tooth_number',
        'tooth_numbers',
        'dentition_type',
        'surface',
        'dental_chart_item_id',
        'visit_id',
        'treatment_plan_id',
        'treatment_plan_item_id',
        'service_id',
        'lab_supplier_id',
        'lab_purchase_id',
        'lab_name',
        'work_type',
        'shade',
        'measurements',
        'expected_lab_cost',
        'actual_lab_cost',
        'lab_supplier_invoice_number',
        'sent_at',
        'due_at',
        'delivered_at',
        'received_at',
        'fitted_at',
        'status',
        'cost',
        'doctor_notes',
        'lab_notes',
        'notes',
        'created_by',
        'updated_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'tooth_numbers' => 'array',
            'sent_at' => 'datetime',
            'due_at' => 'datetime',
            'delivered_at' => 'datetime',
            'received_at' => 'datetime',
            'fitted_at' => 'datetime',
            'cost' => 'decimal:2',
            'expected_lab_cost' => 'decimal:2',
            'actual_lab_cost' => 'decimal:2',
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

    public function doctor(): BelongsTo
    {
        return $this->belongsTo(Doctor::class);
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(ServiceCatalogItem::class, 'service_id');
    }

    public function labSupplier(): BelongsTo
    {
        return $this->belongsTo(Supplier::class, 'lab_supplier_id');
    }

    public function labPurchase(): BelongsTo
    {
        return $this->belongsTo(Purchase::class, 'lab_purchase_id');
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

    public function invoiceItems(): HasMany
    {
        return $this->hasMany(InvoiceItem::class);
    }
}
