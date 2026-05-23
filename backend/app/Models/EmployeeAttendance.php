<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class EmployeeAttendance extends Model
{
    use HasUuids;

    protected $table = 'employee_attendance';

    protected $fillable = ['employee_id', 'attendance_date', 'check_in', 'check_out', 'status', 'notes', 'created_by'];

    protected function casts(): array
    {
        return ['attendance_date' => 'date', 'check_in' => 'datetime', 'check_out' => 'datetime'];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function employee(): BelongsTo
    {
        return $this->belongsTo(Employee::class);
    }
}
