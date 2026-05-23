<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class Payment extends Model
{
    use HasUuids, SoftDeletes;

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'uuid',
        'patient_id',
        'invoice_id',
        'refunded_payment_id',
        'branch_id',
        'cashbox_id',
        'bank_account_id',
        'amount',
        'is_refund',
        'payment_method',
        'payment_date',
        'reference_number',
        'notes',
        'created_by',
        'updated_by',
        'deleted_by',
        'sync_version',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'is_refund' => 'boolean',
            'payment_date' => 'datetime',
            'sync_version' => 'integer',
        ];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Patient::class);
    }

    public function invoice(): BelongsTo
    {
        return $this->belongsTo(Invoice::class);
    }

    public function refundedPayment(): BelongsTo
    {
        return $this->belongsTo(self::class, 'refunded_payment_id');
    }

    public function cashbox(): BelongsTo
    {
        return $this->belongsTo(Cashbox::class);
    }

    public function bankAccount(): BelongsTo
    {
        return $this->belongsTo(BankAccount::class);
    }
}
