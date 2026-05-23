<?php

namespace App\Policies;

use App\Models\Expense;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class ExpensePolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function view(User $user, Expense $expense): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_VIEW);
    }

    public function create(User $user): bool
    {
        return $user->hasPermission(PermissionKey::FINANCE_EXPENSES_CREATE);
    }
}
