<?php

namespace App\Policies;

use App\Support\Permissions\PermissionKey;
use Illuminate\Contracts\Auth\Authenticatable;

class VisitPolicy extends BasePolicy
{
    public function viewAny(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_VIEW);
    }

    public function view(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_VIEW);
    }

    public function create(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_CREATE);
    }

    public function update(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_UPDATE);
    }

    public function delete(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_DELETE);
    }

    public function complete(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::VISITS_COMPLETE);
    }
}
