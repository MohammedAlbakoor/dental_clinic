<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ServiceCatalogItem extends Model
{
    use HasUuids, SoftDeletes;

    protected $table = 'services';

    protected $fillable = [
        'uuid',
        'code',
        'name',
        'category',
        'description',
        'default_unit_price',
        'currency',
        'default_duration_minutes',
        'tooth_type',
        'surface_count',
        'severity',
        'price_editable',
        'requires_lab_work',
        'taxable',
        'is_active',
        'sort_order',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'default_unit_price' => 'decimal:2',
            'default_duration_minutes' => 'integer',
            'surface_count' => 'integer',
            'price_editable' => 'boolean',
            'requires_lab_work' => 'boolean',
            'taxable' => 'boolean',
            'is_active' => 'boolean',
            'sort_order' => 'integer',
            'sync_version' => 'integer',
        ];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    public function pricingRules(): HasMany
    {
        return $this->hasMany(ServicePricingRule::class, 'service_id');
    }
}
