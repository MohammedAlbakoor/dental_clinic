<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class BranchTransfer extends Model
{
    use HasUuids;

    protected $fillable = [
        'inventory_item_id',
        'from_branch_id',
        'to_branch_id',
        'quantity',
        'status',
        'notes',
        'created_by',
        'transfer_date',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'decimal:2',
            'transfer_date' => 'datetime',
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
