<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class PatientConsent extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'patient_id',
        'consent_template_id',
        'template_code',
        'template_version',
        'title',
        'body',
        'status',
        'signed_at',
        'revoked_at',
        'signature_method',
        'signer_name',
        'signature_payload',
        'notes',
        'created_by',
        'updated_by',
        'signed_by',
        'revoked_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'signed_at' => 'datetime',
            'revoked_at' => 'datetime',
            'signature_payload' => 'array',
            'sync_version' => 'integer',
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

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }

    public function template(): BelongsTo
    {
        return $this->belongsTo(ConsentTemplate::class, 'consent_template_id');
    }
}
