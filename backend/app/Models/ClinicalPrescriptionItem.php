<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClinicalPrescriptionItem extends Model
{
    use HasUuids, SoftDeletes;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'uuid',
        'medication_name',
        'dosage',
        'frequency',
        'duration',
        'quantity',
        'instructions',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'sync_version' => 'integer',
        ];
    }

    public function prescription(): BelongsTo
    {
        return $this->belongsTo(ClinicalPrescription::class, 'clinical_prescription_id');
    }
}
