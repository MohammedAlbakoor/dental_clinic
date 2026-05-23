<?php

namespace App\Policies;

use App\Models\Invoice;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class InvoicePolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function view(User $user, Invoice $invoice): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function create(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_INVOICES_CREATE);
    }

    public function update(User $user, Invoice $invoice): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_INVOICES_UPDATE);
    }

    public function delete(User $user, Invoice $invoice): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_INVOICES_DELETE);
    }

    public function void(User $user, Invoice $invoice): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_INVOICES_VOID);
    }

    public function export(User $user, Invoice $invoice): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_INVOICES_EXPORT);
    }
}
