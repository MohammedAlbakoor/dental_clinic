<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Payroll extends Model
{
    use HasUuids;

    protected $fillable = ['year', 'month', 'payroll_date', 'gross_total', 'deductions_total', 'advances_total', 'net_total', 'status', 'created_by'];

    protected function casts(): array
    {
        return [
            'payroll_date' => 'datetime',
            'gross_total' => 'decimal:2',
            'deductions_total' => 'decimal:2',
            'advances_total' => 'decimal:2',
            'net_total' => 'decimal:2',
        ];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    public function items(): HasMany
    {
        return $this->hasMany(PayrollItem::class);
    }
}
