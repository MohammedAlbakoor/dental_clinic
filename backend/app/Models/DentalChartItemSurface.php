<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class DentalChartItemSurface extends Model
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
        'dental_chart_item_id',
        'surface',
        'condition_code',
        'status',
        'severity',
        'notes',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'sync_version' => 'integer',
        ];
    }

    public function item(): BelongsTo
    {
        return $this->belongsTo(DentalChartItem::class, 'dental_chart_item_id');
    }
}
