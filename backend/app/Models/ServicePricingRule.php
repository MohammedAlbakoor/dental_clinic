<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ServicePricingRule extends Model
{
    use HasUuids;

    protected $fillable = [
        'uuid',
        'service_id',
        'tooth_type',
        'surface_count',
        'severity',
        'doctor_id',
        'branch_id',
        'material_type',
        'unit_price',
        'currency',
        'priority',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'surface_count' => 'integer',
            'doctor_id' => 'integer',
            'branch_id' => 'integer',
            'unit_price' => 'decimal:2',
            'priority' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(ServiceCatalogItem::class, 'service_id');
    }
}
