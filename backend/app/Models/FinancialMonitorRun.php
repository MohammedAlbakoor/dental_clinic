<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

class FinancialMonitorRun extends Model
{
    use HasUuids;

    public const STATUS_OK = 'ok';

    public const STATUS_DEGRADED = 'degraded';

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'uuid',
        'status',
        'total_issues',
        'checks',
        'started_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'checks' => 'array',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
            'total_issues' => 'integer',
        ];
    }
}
