<?php

namespace App\Policies;

use Illuminate\Contracts\Auth\Authenticatable;

abstract class BasePolicy
{
    public function before(Authenticatable $user, string $ability): ?bool
    {
        return null;
    }

    protected function hasPermission(Authenticatable $user, string $permission): bool
    {
        if (method_exists($user, 'hasPermission')) {
            return $user->hasPermission($permission);
        }

        return method_exists($user, 'can') && $user->can($permission);
    }

    protected function hasAnyPermission(Authenticatable $user, array $permissions): bool
    {
        foreach ($permissions as $permission) {
            if ($this->hasPermission($user, $permission)) {
                return true;
            }
        }

        return false;
    }
}
