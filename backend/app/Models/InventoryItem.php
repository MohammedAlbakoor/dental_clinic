<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class InventoryItem extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'name',
        'category_id',
        'sku',
        'barcode',
        'supplier_id',
        'unit',
        'quantity_on_hand',
        'minimum_quantity',
        'expiry_date',
        'purchase_price',
        'selling_price',
        'storage_location',
        'branch_id',
        'status',
        'created_by',
        'updated_by',
        'deleted_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'quantity_on_hand' => 'decimal:2',
            'minimum_quantity' => 'decimal:2',
            'expiry_date' => 'datetime',
            'purchase_price' => 'decimal:2',
            'selling_price' => 'decimal:2',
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

    public function category(): BelongsTo
    {
        return $this->belongsTo(InventoryCategory::class, 'category_id');
    }

    public function supplier(): BelongsTo
    {
        return $this->belongsTo(Supplier::class);
    }

    public function movements(): HasMany
    {
        return $this->hasMany(InventoryMovement::class);
    }

    public function treatmentStockUsages(): HasMany
    {
        return $this->hasMany(TreatmentStockUsage::class);
    }
}
