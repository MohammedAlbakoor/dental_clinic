<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Roles\StoreRoleRequest;
use App\Http\Requests\Roles\UpdateRoleRequest;
use App\Http\Resources\RoleResource;
use App\Models\Role;
use App\Models\User;
use App\Services\Roles\RoleService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RoleController extends ApiController
{
    public function __construct(private readonly RoleService $roleService) {}

    public function index(Request $request): JsonResponse
    {
        $roles = Role::query()
            ->with('permissions')
            ->orderBy('name')
            ->paginate($this->perPage($request))
            ->through(fn (Role $role): RoleResource => new RoleResource($role));

        return ApiResponse::paginated($roles);
    }

    public function store(StoreRoleRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $role = $this->roleService->create($request->validated(), $actor);

        return ApiResponse::created(new RoleResource($role), 'Role created.');
    }

    public function update(UpdateRoleRequest $request, Role $role): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $role = $this->roleService->update($role, $request->validated(), $actor);

        return ApiResponse::success(new RoleResource($role), 'Role updated.');
    }

    public function destroy(Request $request, Role $role): JsonResponse
    {
        if ($role->is_system) {
            return ApiResponse::error('System roles cannot be deleted.', Response::HTTP_CONFLICT);
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $this->roleService->delete($role, $actor);

        return ApiResponse::success(message: 'Role deleted.');
    }

}
