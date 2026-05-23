<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PatientMedicalHistory extends Model
{
    use HasUuids;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'patient_id',
        'chronic_diseases',
        'allergies',
        'current_medications',
        'previous_surgeries',
        'pregnancy_status',
        'has_diabetes',
        'has_hypertension',
        'has_heart_disease',
        'is_smoker',
        'medical_notes',
    ];

    protected function casts(): array
    {
        return [
            'chronic_diseases' => 'array',
            'allergies' => 'array',
            'current_medications' => 'array',
            'has_diabetes' => 'boolean',
            'has_hypertension' => 'boolean',
            'has_heart_disease' => 'boolean',
            'is_smoker' => 'boolean',
        ];
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }
}
