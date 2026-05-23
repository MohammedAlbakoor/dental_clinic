<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

class PortalToken extends Model
{
    use HasUuids, SoftDeletes;

    public const DEFAULT_VISIBILITY = [
        'overview' => true,
        'appointments' => true,
        'visits' => true,
        'treatment_plans' => true,
        'invoices' => true,
        'payments' => true,
        'prescriptions' => false,
    ];

    protected $fillable = [
        'patient_id',
        'token_hash',
        'visibility',
        'expires_at',
        'revoked_at',
        'last_used_at',
        'created_by',
        'updated_by',
    ];

    protected function casts(): array
    {
        return [
            'visibility' => 'array',
            'expires_at' => 'datetime',
            'revoked_at' => 'datetime',
            'last_used_at' => 'datetime',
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

    public function isUsable(): bool
    {
        return $this->revoked_at === null &&
            ($this->expires_at === null || $this->expires_at->isFuture());
    }

    public function effectiveVisibility(): array
    {
        return array_replace(self::DEFAULT_VISIBILITY, $this->visibility ?? []);
    }

    public static function hashToken(string $token): string
    {
        return hash('sha256', $token);
    }

    public static function issueForPatient(
        Patient $patient,
        ?User $actor = null,
        ?Carbon $expiresAt = null,
        array $visibility = self::DEFAULT_VISIBILITY,
    ): array {
        $plainToken = Str::random(64);

        $portalToken = self::query()->create([
            'patient_id' => $patient->id,
            'token_hash' => self::hashToken($plainToken),
            'visibility' => array_replace(self::DEFAULT_VISIBILITY, $visibility),
            'expires_at' => $expiresAt ?? now()->addDays(30),
            'created_by' => $actor?->id,
            'updated_by' => $actor?->id,
        ]);

        return [$portalToken, $plainToken];
    }
}
