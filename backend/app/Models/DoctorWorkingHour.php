<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DoctorWorkingHour extends Model
{
    protected $fillable = ['doctor_id', 'weekday', 'start_time', 'end_time', 'branch_id'];
}
