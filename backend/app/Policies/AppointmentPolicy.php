<?php

namespace App\Policies;

use App\Support\Permissions\PermissionKey;
use Illuminate\Contracts\Auth\Authenticatable;

class AppointmentPolicy extends BasePolicy
{
    public function viewAny(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_VIEW);
    }

    public function view(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_VIEW);
    }

    public function create(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_CREATE);
    }

    public function update(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_UPDATE);
    }

    public function delete(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_DELETE);
    }

    public function reschedule(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_RESCHEDULE);
    }

    public function cancel(Authenticatable $user): bool
    {
        return $this->hasPermission($user, PermissionKey::APPOINTMENTS_CANCEL);
    }
}
