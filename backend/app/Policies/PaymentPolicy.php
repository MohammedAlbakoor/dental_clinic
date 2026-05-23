<?php

namespace App\Policies;

use App\Models\Payment;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class PaymentPolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function view(User $user, Payment $payment): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function create(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_PAYMENTS_CREATE);
    }

    public function update(User $user, Payment $payment): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_PAYMENTS_UPDATE);
    }

    public function delete(User $user, Payment $payment): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_PAYMENTS_DELETE);
    }

    public function refund(User $user, Payment $payment): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_PAYMENTS_REFUND);
    }
}
