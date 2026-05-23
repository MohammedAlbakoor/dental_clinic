<?php

namespace App\Services\Users;

use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;

final class UserService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function create(array $data, ?User $actor): User
    {
        $user = User::query()->create($data);

        $this->auditLogService->record(
            new AuditEvent('users.created', User::class, (string) $user->id, [
                'email' => $user->email,
                'role_id' => $user->role_id,
            ]),
            $actor,
        );

        return $user->load('role.permissions');
    }

    public function update(User $user, array $data, ?User $actor): User
    {
        $user->fill($data);
        $user->save();

        $this->auditLogService->record(
            new AuditEvent('users.updated', User::class, (string) $user->id, [
                'changed' => array_keys($data),
                'role_id' => $user->role_id,
                'status' => $user->status,
            ]),
            $actor,
        );

        return $user->load('role.permissions');
    }

    public function delete(User $user, ?User $actor): void
    {
        $user->delete();

        $this->auditLogService->record(
            new AuditEvent('users.deleted', User::class, (string) $user->id, [
                'email' => $user->email,
            ]),
            $actor,
        );
    }
}
