<?php

namespace App\Policies;

use App\Models\Patient;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class PatientPolicy extends BasePolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasPermission(PermissionKey::PATIENTS_VIEW);
    }

    public function view(User $user, Patient $patient): bool
    {
        return $user->hasPermission(PermissionKey::PATIENTS_VIEW);
    }

    public function create(User $user): bool
    {
        return $user->hasPermission(PermissionKey::PATIENTS_CREATE);
    }

    public function update(User $user, Patient $patient): bool
    {
        return $user->hasPermission(PermissionKey::PATIENTS_UPDATE);
    }

    public function delete(User $user, Patient $patient): bool
    {
        return $user->hasPermission(PermissionKey::PATIENTS_DELETE);
    }
}
