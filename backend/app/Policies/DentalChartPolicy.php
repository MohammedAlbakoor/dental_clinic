<?php

namespace App\Policies;

use App\Models\DentalChartItem;
use App\Models\User;
use App\Support\Permissions\PermissionKey;

class DentalChartPolicy extends BasePolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasPermission(PermissionKey::DENTAL_CHART_VIEW);
    }

    public function view(User $user, DentalChartItem $item): bool
    {
        return $user->hasPermission(PermissionKey::DENTAL_CHART_VIEW);
    }

    public function create(User $user): bool
    {
        return $user->hasPermission(PermissionKey::DENTAL_CHART_CREATE);
    }

    public function update(User $user, DentalChartItem $item): bool
    {
        return $user->hasPermission(PermissionKey::DENTAL_CHART_UPDATE);
    }

    public function delete(User $user, DentalChartItem $item): bool
    {
        return $user->hasPermission(PermissionKey::DENTAL_CHART_DELETE);
    }
}
