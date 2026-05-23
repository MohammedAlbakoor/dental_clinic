<?php

namespace App\Policies;

use App\Models\User;
use App\Support\Permissions\PermissionKey;

class UserPolicy extends BasePolicy
{
    public function manage(User $user): bool
    {
        return $user->hasPermission(PermissionKey::USERS_MANAGE);
    }
}
