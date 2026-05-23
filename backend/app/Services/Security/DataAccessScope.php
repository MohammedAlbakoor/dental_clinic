<?php

namespace App\Services\Security;

use App\Models\Appointment;
use App\Models\ClinicalAttachment;
use App\Models\Doctor;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\InvoiceAttachment;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\SupplierPayment;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;

final class DataAccessScope
{
    /**
     * @return array<int>|null Null means unrestricted; an empty array means explicitly scoped with no allowed branches.
     */
    public function branchIds(?User $user): ?array
    {
        if (! $user || $this->hasUnrestrictedBranchAccess($user)) {
            return null;
        }

        $ids = $user->branches()->pluck('branches.id')->map(fn ($id): int => (int) $id)->all();

        return $ids === [] && $this->roleScopeMode($user, 'branch_scope_mode') === Role::SCOPE_SCOPED
            ? []
            : ($ids === [] ? null : $ids);
    }

    /**
     * @return array<int>|null Null means unrestricted; an empty array means explicitly scoped with no allowed doctors.
     */
    public function doctorIds(?User $user): ?array
    {
        if (! $user || $this->hasUnrestrictedDoctorAccess($user)) {
            return null;
        }

        $ids = $user->doctorAccess()->pluck('doctors.id')
            ->merge(Doctor::query()->where('user_id', $user->id)->pluck('id'))
            ->map(fn ($id): int => (int) $id)
            ->unique()
            ->values()
            ->all();

        return $ids === [] && $this->roleScopeMode($user, 'doctor_scope_mode') === Role::SCOPE_SCOPED
            ? []
            : ($ids === [] ? null : $ids);
    }

    public function applyBranch(Builder $query, ?User $user, string $column = 'branch_id'): Builder
    {
        $ids = $this->branchIds($user);
        if ($ids === null) {
            return $query;
        }

        return $ids === []
            ? $query->whereRaw('1 = 0')
            : $query->whereIn($column, $ids);
    }

    public function applyDoctor(Builder $query, ?User $user, string $column = 'doctor_id'): Builder
    {
        $ids = $this->doctorIds($user);
        if ($ids === null) {
            return $query;
        }

        return $ids === []
            ? $query->whereRaw('1 = 0')
            : $query->whereIn($column, $ids);
    }

    public function applyPatient(Builder $query, ?User $user): Builder
    {
        $branchIds = $this->branchIds($user);
        if ($branchIds !== null) {
            $branchIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn('branch_id', $branchIds);
        }

        $doctorIds = $this->doctorIds($user);
        if ($doctorIds !== null) {
            if ($doctorIds === []) {
                return $query->whereRaw('1 = 0');
            }

            $query->where(function (Builder $nested) use ($doctorIds): void {
                $nested->whereHas('appointments', fn (Builder $appointments) => $appointments->whereIn('doctor_id', $doctorIds))
                    ->orWhereHas('visits', fn (Builder $visits) => $visits->whereIn('doctor_id', $doctorIds))
                    ->orWhereHas('treatmentPlans', fn (Builder $plans) => $plans->whereIn('doctor_id', $doctorIds))
                    ->orWhereHas('invoices', fn (Builder $invoices) => $invoices->whereIn('doctor_id', $doctorIds));
            });
        }

        return $query;
    }

    public function applyAppointment(Builder $query, ?User $user): Builder
    {
        return $this->applyDoctor($this->applyBranch($query, $user), $user);
    }

    public function applyVisit(Builder $query, ?User $user): Builder
    {
        return $this->applyDoctor($this->applyBranch($query, $user), $user);
    }

    public function applyInvoice(Builder $query, ?User $user): Builder
    {
        return $this->applyDoctor($this->applyBranch($query, $user), $user);
    }

    public function applyTreatmentPlan(Builder $query, ?User $user): Builder
    {
        return $this->applyDoctor($this->applyBranch($query, $user), $user);
    }

    public function applyPayment(Builder $query, ?User $user): Builder
    {
        $this->applyBranch($query, $user);

        $doctorIds = $this->doctorIds($user);
        if ($doctorIds !== null) {
            $doctorIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereHas('invoice', fn (Builder $invoice) => $invoice->whereIn('doctor_id', $doctorIds));
        }

        return $query;
    }

    public function applyInventory(Builder $query, ?User $user): Builder
    {
        return $this->applyBranch($query, $user);
    }

    public function applyPurchase(Builder $query, ?User $user): Builder
    {
        return $this->applyBranch($query, $user);
    }

    public function applySupplierPayment(Builder $query, ?User $user): Builder
    {
        return $this->applyBranch($query, $user);
    }

    public function applyDoctorList(Builder $query, ?User $user): Builder
    {
        $ids = $this->doctorIds($user);
        if ($ids === null) {
            return $query;
        }

        return $ids === []
            ? $query->whereRaw('1 = 0')
            : $query->whereIn('id', $ids);
    }

    public function canAccessPatient(Patient $patient, ?User $user): bool
    {
        return Patient::query()
            ->whereKey($patient->getKey())
            ->tap(fn (Builder $query) => $this->applyPatient($query, $user))
            ->exists();
    }

    public function canAccessAppointment(Appointment $appointment, ?User $user): bool
    {
        return Appointment::query()
            ->whereKey($appointment->getKey())
            ->tap(fn (Builder $query) => $this->applyAppointment($query, $user))
            ->exists();
    }

    public function canAccessVisit(Visit $visit, ?User $user): bool
    {
        return Visit::query()
            ->whereKey($visit->getKey())
            ->tap(fn (Builder $query) => $this->applyVisit($query, $user))
            ->exists();
    }

    public function canAccessInvoice(Invoice $invoice, ?User $user): bool
    {
        return Invoice::query()
            ->whereKey($invoice->getKey())
            ->tap(fn (Builder $query) => $this->applyInvoice($query, $user))
            ->exists();
    }

    public function canAccessTreatmentPlan(TreatmentPlan $plan, ?User $user): bool
    {
        return TreatmentPlan::query()
            ->whereKey($plan->getKey())
            ->tap(fn (Builder $query) => $this->applyTreatmentPlan($query, $user))
            ->exists();
    }

    public function canAccessPayment(Payment $payment, ?User $user): bool
    {
        return Payment::query()
            ->whereKey($payment->getKey())
            ->tap(fn (Builder $query) => $this->applyPayment($query, $user))
            ->exists();
    }

    public function canAccessInventoryItem(InventoryItem $item, ?User $user): bool
    {
        return InventoryItem::query()
            ->whereKey($item->getKey())
            ->tap(fn (Builder $query) => $this->applyInventory($query, $user))
            ->exists();
    }

    public function canAccessPurchase(Purchase $purchase, ?User $user): bool
    {
        return Purchase::query()
            ->whereKey($purchase->getKey())
            ->tap(fn (Builder $query) => $this->applyPurchase($query, $user))
            ->exists();
    }

    public function canAccessSupplierPayment(SupplierPayment $payment, ?User $user): bool
    {
        return SupplierPayment::query()
            ->whereKey($payment->getKey())
            ->tap(fn (Builder $query) => $this->applySupplierPayment($query, $user))
            ->exists();
    }

    public function canAccessDoctor(Doctor $doctor, ?User $user): bool
    {
        return Doctor::query()
            ->whereKey($doctor->getKey())
            ->tap(fn (Builder $query) => $this->applyDoctorList($query, $user))
            ->exists();
    }

    public function canAccessClinicalAttachment(ClinicalAttachment $attachment, ?User $user): bool
    {
        $attachment->loadMissing('patient');

        return $attachment->patient instanceof Patient
            && $this->canAccessPatient($attachment->patient, $user);
    }

    public function canAccessInvoiceAttachment(InvoiceAttachment $attachment, ?User $user): bool
    {
        $attachment->loadMissing('invoice');

        return $attachment->invoice instanceof Invoice
            && $this->canAccessInvoice($attachment->invoice, $user);
    }

    public function isBranchAllowed(?User $user, ?int $branchId): bool
    {
        $ids = $this->branchIds($user);

        if ($ids === null) {
            return true;
        }

        return $branchId !== null && in_array($branchId, $ids, true);
    }

    public function isDoctorAllowed(?User $user, ?int $doctorId): bool
    {
        $ids = $this->doctorIds($user);

        if ($ids === null) {
            return true;
        }

        return $doctorId !== null && in_array($doctorId, $ids, true);
    }

    private function hasUnrestrictedBranchAccess(User $user): bool
    {
        return $user->hasPermission(PermissionKey::USERS_MANAGE)
            || $user->hasPermission(PermissionKey::SETTINGS_BRANCH_MANAGE);
    }

    private function hasUnrestrictedDoctorAccess(User $user): bool
    {
        return $user->hasPermission(PermissionKey::USERS_MANAGE)
            || $user->hasPermission(PermissionKey::DOCTORS_UPDATE)
            || $user->hasPermission(PermissionKey::COMMISSIONS_MANAGE);
    }

    private function roleScopeMode(User $user, string $column): string
    {
        $user->loadMissing('role');

        return (string) ($user->role?->{$column} ?? Role::SCOPE_UNRESTRICTED);
    }
}
