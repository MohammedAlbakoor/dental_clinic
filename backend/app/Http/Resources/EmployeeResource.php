<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class EmployeeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'name' => $this->name,
            'phone' => $this->phone,
            'email' => $this->email,
            'job_title' => $this->job_title,
            'salary' => (float) $this->salary,
            'hire_date' => $this->hire_date?->toISOString(),
            'branch_id' => $this->branch_id,
            'status' => $this->status,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
