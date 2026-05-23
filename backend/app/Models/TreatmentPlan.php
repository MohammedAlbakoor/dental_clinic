<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class TreatmentPlan extends Model
{
    use HasUuids, SoftDeletes;

    protected static function booted(): void
    {
        static::creating(function (TreatmentPlan $plan): void {
            if (! $plan->plan_number) {
                $plan->plan_number = 'TP-'.now()->format('Ymd').'-'.str_pad((string) (self::query()->count() + 1), 4, '0', STR_PAD_LEFT);
            }
        });
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    protected $fillable = [
        'patient_id',
        'doctor_id',
        'branch_id',
        'plan_number',
        'title',
        'diagnosis',
        'summary',
        'priority',
        'status',
        'approval_status',
        'estimated_total',
        'progress_percent',
        'submitted_at',
        'approved_at',
        'rejected_at',
        'patient_approved_at',
        'completed_at',
        'approval_note',
        'notes',
        'created_by',
        'updated_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'estimated_total' => 'decimal:2',
            'progress_percent' => 'integer',
            'submitted_at' => 'datetime',
            'approved_at' => 'datetime',
            'rejected_at' => 'datetime',
            'patient_approved_at' => 'datetime',
            'completed_at' => 'datetime',
            'sync_version' => 'integer',
        ];
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }

    public function doctor(): BelongsTo
    {
        return $this->belongsTo(Doctor::class);
    }

    public function stages(): HasMany
    {
        return $this->hasMany(TreatmentPlanStage::class)->orderBy('sequence');
    }

    public function items(): HasMany
    {
        return $this->hasMany(TreatmentPlanItem::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function updater(): BelongsTo
    {
        return $this->belongsTo(User::class, 'updated_by');
    }
}
