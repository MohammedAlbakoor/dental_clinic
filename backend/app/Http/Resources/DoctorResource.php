<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DoctorResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'name' => $this->name,
            'specialty' => $this->specialty,
            'phone' => $this->phone,
            'email' => $this->email,
            'color' => $this->color,
            'commission_type' => $this->commission_type,
            'commission_value' => (float) $this->commission_value,
            'status' => $this->status,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
