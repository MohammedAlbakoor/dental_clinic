<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class EmployeeAttendanceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'employee_id' => $this->employee_id,
            'employee_uuid' => $this->employee?->uuid,
            'employee_name' => $this->employee?->name,
            'attendance_date' => $this->attendance_date?->toDateString(),
            'check_in' => $this->check_in?->toISOString(),
            'check_out' => $this->check_out?->toISOString(),
            'status' => $this->status,
            'notes' => $this->notes,
        ];
    }
}
