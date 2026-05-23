<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InvoiceItem extends Model
{
    use HasUuids;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'uuid',
        'invoice_id',
        'service_id',
        'treatment_plan_item_id',
        'visit_id',
        'clinical_lab_case_id',
        'tooth_number',
        'surface',
        'description',
        'quantity',
        'unit_price',
        'catalog_unit_price',
        'price_override_reason',
        'discount_value',
        'tax_value',
        'total',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'decimal:2',
            'unit_price' => 'decimal:2',
            'catalog_unit_price' => 'decimal:2',
            'discount_value' => 'decimal:2',
            'tax_value' => 'decimal:2',
            'total' => 'decimal:2',
            'sync_version' => 'integer',
        ];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    public function invoice(): BelongsTo
    {
        return $this->belongsTo(Invoice::class);
    }

    public function treatmentPlanItem(): BelongsTo
    {
        return $this->belongsTo(TreatmentPlanItem::class);
    }

    public function visit(): BelongsTo
    {
        return $this->belongsTo(Visit::class);
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(ServiceCatalogItem::class, 'service_id');
    }

    public function clinicalLabCase(): BelongsTo
    {
        return $this->belongsTo(ClinicalLabCase::class);
    }
}
