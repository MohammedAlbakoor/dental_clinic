<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InventoryItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'name' => $this->name,
            'category_id' => $this->category_id,
            'category_code' => $this->category?->code,
            'category_name' => $this->category?->name,
            'sku' => $this->sku,
            'barcode' => $this->barcode,
            'supplier_id' => $this->supplier_id,
            'supplier_uuid' => $this->supplier?->uuid,
            'supplier_name' => $this->supplier?->name,
            'unit' => $this->unit,
            'quantity_on_hand' => (float) $this->quantity_on_hand,
            'minimum_quantity' => (float) $this->minimum_quantity,
            'expiry_date' => $this->expiry_date?->toISOString(),
            'purchase_price' => (float) $this->purchase_price,
            'selling_price' => $this->selling_price === null ? null : (float) $this->selling_price,
            'storage_location' => $this->storage_location,
            'branch_id' => $this->branch_id,
            'status' => $this->status,
            'is_low_stock' => (float) $this->quantity_on_hand <= (float) $this->minimum_quantity,
            'is_expiring_soon' => $this->expiry_date !== null && $this->expiry_date->between(now(), now()->addDays((int) config('inventory.expiry_alert_days', 60))),
            'stock_value' => round((float) $this->quantity_on_hand * (float) $this->purchase_price, 2),
            'sync_version' => $this->sync_version,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
