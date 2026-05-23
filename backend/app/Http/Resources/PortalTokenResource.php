<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PortalTokenResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'patient_uuid' => $this->patient?->uuid,
            'visibility' => $this->effectiveVisibility(),
            'expires_at' => $this->expires_at?->toISOString(),
            'revoked_at' => $this->revoked_at?->toISOString(),
            'last_used_at' => $this->last_used_at?->toISOString(),
            'is_active' => $this->isUsable(),
        ];
    }
}
