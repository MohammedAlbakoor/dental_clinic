<?php

namespace App\Services\Roles;

use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;

final class RoleService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function create(array $data, ?User $actor): Role
    {
        $role = Role::query()->create([
            'name' => $data['name'],
            'description' => $data['description'] ?? null,
            'branch_scope_mode' => $data['branch_scope_mode'] ?? Role::SCOPE_UNRESTRICTED,
            'doctor_scope_mode' => $data['doctor_scope_mode'] ?? Role::SCOPE_UNRESTRICTED,
        ]);

        $this->syncPermissions($role, $data['permissions'] ?? []);

        $this->auditLogService->record(
            new AuditEvent('roles.created', Role::class, (string) $role->id, [
                'name' => $role->name,
                'permissions' => $data['permissions'] ?? [],
            ]),
            $actor,
        );

        return $role->load('permissions');
    }

    public function update(Role $role, array $data, ?User $actor): Role
    {
        $role->fill(array_intersect_key($data, array_flip([
            'name',
            'description',
            'branch_scope_mode',
            'doctor_scope_mode',
        ])));
        $role->save();

        if (array_key_exists('permissions', $data)) {
            $this->syncPermissions($role, $data['permissions']);
        }

        $this->auditLogService->record(
            new AuditEvent('roles.updated', Role::class, (string) $role->id, [
                'changed' => array_keys($data),
                'permissions' => $data['permissions'] ?? null,
            ]),
            $actor,
        );

        return $role->load('permissions');
    }

    public function delete(Role $role, ?User $actor): void
    {
        $role->delete();

        $this->auditLogService->record(
            new AuditEvent('roles.deleted', Role::class, (string) $role->id, [
                'name' => $role->name,
            ]),
            $actor,
        );
    }

    private function syncPermissions(Role $role, array $keys): void
    {
        $permissionIds = Permission::query()
            ->whereIn('key', $keys)
            ->pluck('id')
            ->all();

        $role->permissions()->sync($permissionIds);
    }
}
