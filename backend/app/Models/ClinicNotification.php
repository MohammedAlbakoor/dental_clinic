<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClinicNotification extends Model
{
    use HasUuids, SoftDeletes;

    protected $table = 'app_notifications';

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    protected $fillable = [
        'user_id',
        'actor_id',
        'type',
        'category',
        'priority',
        'status',
        'channel',
        'title',
        'body',
        'data',
        'action_url',
        'source_type',
        'source_id',
        'scheduled_for',
        'delivered_at',
        'read_at',
        'dismissed_at',
        'expires_at',
        'push_ready',
        'push_payload',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'data' => 'array',
            'push_payload' => 'array',
            'push_ready' => 'boolean',
            'sync_version' => 'integer',
            'scheduled_for' => 'datetime',
            'delivered_at' => 'datetime',
            'read_at' => 'datetime',
            'dismissed_at' => 'datetime',
            'expires_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function actor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'actor_id');
    }

    public function deliveryLogs(): HasMany
    {
        return $this->hasMany(NotificationDeliveryLog::class, 'notification_id');
    }
}
