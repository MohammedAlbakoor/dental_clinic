<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PortalAccessLog extends Model
{
    protected $fillable = [
        'portal_token_id',
        'patient_id',
        'event',
        'ip_address',
        'user_agent',
    ];

    public function portalToken(): BelongsTo
    {
        return $this->belongsTo(PortalToken::class);
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }
}
