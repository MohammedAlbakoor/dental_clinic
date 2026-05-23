<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class BackupSchedule extends Model
{
    use HasUuids, SoftDeletes;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    protected $fillable = [
        'name',
        'enabled',
        'frequency',
        'time_of_day',
        'timezone',
        'target_disk',
        'cloud_enabled',
        'cloud_disk',
        'include_attachments',
        'retention_days',
        'next_run_at',
        'last_run_at',
        'last_backup_id',
        'metadata',
        'created_by',
        'updated_by',
    ];

    protected function casts(): array
    {
        return [
            'enabled' => 'boolean',
            'cloud_enabled' => 'boolean',
            'include_attachments' => 'boolean',
            'retention_days' => 'integer',
            'next_run_at' => 'datetime',
            'last_run_at' => 'datetime',
            'metadata' => 'array',
        ];
    }

    public function lastBackup(): BelongsTo
    {
        return $this->belongsTo(BackupRun::class, 'last_backup_id');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
