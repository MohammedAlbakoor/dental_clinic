<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DoctorCommission extends Model
{
    use HasUuids;

    protected $fillable = ['doctor_id', 'invoice_id', 'revenue_amount', 'commission_amount', 'commission_date', 'status', 'notes'];

    protected function casts(): array
    {
        return ['revenue_amount' => 'decimal:2', 'commission_amount' => 'decimal:2', 'commission_date' => 'datetime'];
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function doctor(): BelongsTo
    {
        return $this->belongsTo(Doctor::class);
    }
}
