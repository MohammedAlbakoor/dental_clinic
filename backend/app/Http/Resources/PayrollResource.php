<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PayrollResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'year' => $this->year,
            'month' => $this->month,
            'payroll_date' => $this->payroll_date?->toISOString(),
            'gross_total' => (float) $this->gross_total,
            'deductions_total' => (float) $this->deductions_total,
            'advances_total' => (float) $this->advances_total,
            'net_total' => (float) $this->net_total,
            'status' => $this->status,
            'items' => $this->whenLoaded('items', fn () => $this->items->map(fn ($item): array => [
                'employee_uuid' => $item->employee?->uuid,
                'employee_name' => $item->employee?->name,
                'base_salary' => (float) $item->base_salary,
                'advances' => (float) $item->advances,
                'deductions' => (float) $item->deductions,
                'net_salary' => (float) $item->net_salary,
            ])->values()),
        ];
    }
}
