<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class StockAdjustment extends Model
{
    use HasUuids;

    protected $fillable = [
        'inventory_item_id',
        'branch_id',
        'quantity_change',
        'reason',
        'notes',
        'created_by',
        'adjustment_date',
    ];

    protected function casts(): array
    {
        return [
            'quantity_change' => 'decimal:2',
            'adjustment_date' => 'datetime',
        ];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function inventoryItem(): BelongsTo
    {
        return $this->belongsTo(InventoryItem::class);
    }
}
