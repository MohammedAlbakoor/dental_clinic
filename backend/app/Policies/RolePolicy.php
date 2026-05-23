<?php

namespace App\Policies;

use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class RolePolicy extends BasePolicy
{
    public function manage(User $user, ?Role $role = null): bool
    {
        return $user->hasPermission(PermissionKey::USERS_MANAGE);
    }
}
