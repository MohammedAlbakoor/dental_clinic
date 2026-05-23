<?php

namespace App\Models;

use App\Enums\PatientStatus;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

class Patient extends Model
{
    use HasFactory, HasUuids, SoftDeletes;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'clinic_id',
        'branch_id',
        'file_number',
        'full_name',
        'phone',
        'phone_normalized',
        'whatsapp',
        'whatsapp_normalized',
        'email',
        'email_normalized',
        'gender',
        'birth_date',
        'age_cached',
        'address',
        'city',
        'occupation',
        'marital_status',
        'referral_source',
        'avatar_file_id',
        'status',
        'notes',
        'created_by',
        'updated_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'birth_date' => 'date',
            'sync_version' => 'integer',
        ];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    public static function normalizePhone(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $digits = preg_replace('/\D+/', '', strtr($value, [
            '٠' => '0',
            '١' => '1',
            '٢' => '2',
            '٣' => '3',
            '٤' => '4',
            '٥' => '5',
            '٦' => '6',
            '٧' => '7',
            '٨' => '8',
            '٩' => '9',
            '۰' => '0',
            '۱' => '1',
            '۲' => '2',
            '۳' => '3',
            '۴' => '4',
            '۵' => '5',
            '۶' => '6',
            '۷' => '7',
            '۸' => '8',
            '۹' => '9',
        ]));

        if ($digits === null || $digits === '') {
            return null;
        }

        if (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        }

        return $digits === '' ? null : $digits;
    }

    public static function normalizeEmail(?string $value): ?string
    {
        $email = $value === null ? null : mb_strtolower(trim($value));

        return $email === '' ? null : $email;
    }

    protected function phone(): Attribute
    {
        return Attribute::make(
            set: fn (?string $value): array => [
                'phone' => $value === null ? null : trim($value),
                'phone_normalized' => self::normalizePhone($value),
            ],
        );
    }

    protected function whatsapp(): Attribute
    {
        return Attribute::make(
            set: fn (?string $value): array => [
                'whatsapp' => $value === null ? null : trim($value),
                'whatsapp_normalized' => self::normalizePhone($value),
            ],
        );
    }

    protected function email(): Attribute
    {
        return Attribute::make(
            set: fn (?string $value): array => [
                'email' => $value === null ? null : trim($value),
                'email_normalized' => self::normalizeEmail($value),
            ],
        );
    }

    public function medicalHistory(): HasOne
    {
        return $this->hasOne(PatientMedicalHistory::class);
    }

    public function tags(): BelongsToMany
    {
        return $this->belongsToMany(PatientTag::class, 'patient_tag_links', 'patient_id', 'tag_id');
    }

    public function appointments(): HasMany
    {
        return $this->hasMany(Appointment::class);
    }

    public function visits(): HasMany
    {
        return $this->hasMany(Visit::class);
    }

    public function treatmentPlans(): HasMany
    {
        return $this->hasMany(TreatmentPlan::class);
    }

    public function invoices(): HasMany
    {
        return $this->hasMany(Invoice::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function treatmentStockUsages(): HasMany
    {
        return $this->hasMany(TreatmentStockUsage::class);
    }

    public function consents(): HasMany
    {
        return $this->hasMany(PatientConsent::class);
    }

    public function portalTokens(): HasMany
    {
        return $this->hasMany(PortalToken::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function updater(): BelongsTo
    {
        return $this->belongsTo(User::class, 'updated_by');
    }

    public function isVip(): bool
    {
        return $this->status === PatientStatus::Vip->value;
    }
}
