<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PayrollItem extends Model
{
    protected $fillable = ['payroll_id', 'employee_id', 'base_salary', 'advances', 'deductions', 'net_salary', 'notes'];

    protected function casts(): array
    {
        return [
            'base_salary' => 'decimal:2',
            'advances' => 'decimal:2',
            'deductions' => 'decimal:2',
            'net_salary' => 'decimal:2',
        ];
    }

    public function employee(): BelongsTo
    {
        return $this->belongsTo(Employee::class);
    }
}
