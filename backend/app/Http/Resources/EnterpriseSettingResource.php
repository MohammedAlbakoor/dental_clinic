<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class EnterpriseSettingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'category' => $this->category,
            'key' => $this->key,
            'scope_type' => $this->scope_type,
            'scope_key' => $this->scope_key,
            'clinic_id' => $this->clinic_id,
            'branch_id' => $this->branch_id,
            'user_uuid' => $this->user?->uuid,
            'value' => $this->is_sensitive ? null : $this->value,
            'value_type' => $this->value_type,
            'label' => $this->label,
            'description' => $this->description,
            'is_sensitive' => (bool) $this->is_sensitive,
            'is_overridable' => (bool) $this->is_overridable,
            'sync_status' => $this->sync_status,
            'sync_version' => (int) $this->sync_version,
            'last_synced_at' => $this->last_synced_at?->toISOString(),
            'device_id' => $this->device_id,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
            'deleted_at' => $this->deleted_at?->toISOString(),
        ];
    }
}
