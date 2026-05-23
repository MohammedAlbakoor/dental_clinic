<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DoctorCommissionRule extends Model
{
    protected $fillable = ['doctor_id', 'commission_type', 'commission_value', 'service_id'];

    protected function casts(): array
    {
        return ['commission_value' => 'decimal:2'];
    }
}
