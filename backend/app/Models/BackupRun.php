<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class BackupRun extends Model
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
        'type',
        'status',
        'source_backup_id',
        'storage_disk',
        'storage_path',
        'filename',
        'format',
        'checksum',
        'size_bytes',
        'include_attachments',
        'cloud_enabled',
        'cloud_disk',
        'cloud_path',
        'validation_status',
        'validation_report',
        'metadata',
        'error_message',
        'restore_mode',
        'requested_by',
        'started_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'size_bytes' => 'integer',
            'include_attachments' => 'boolean',
            'cloud_enabled' => 'boolean',
            'validation_report' => 'array',
            'metadata' => 'array',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function requester(): BelongsTo
    {
        return $this->belongsTo(User::class, 'requested_by');
    }

    public function sourceBackup(): BelongsTo
    {
        return $this->belongsTo(self::class, 'source_backup_id');
    }
}
