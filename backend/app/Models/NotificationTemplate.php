<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class NotificationTemplate extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'uuid',
        'key',
        'category',
        'type',
        'priority',
        'channel',
        'title',
        'body',
        'action_url',
        'data',
        'enabled',
        'sort_order',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'data' => 'array',
            'enabled' => 'boolean',
            'sort_order' => 'integer',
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
}
