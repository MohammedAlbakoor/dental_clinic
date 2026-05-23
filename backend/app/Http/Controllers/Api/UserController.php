<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Users\StoreUserRequest;
use App\Http\Requests\Users\UpdateUserRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Users\UserService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class UserController extends ApiController
{
    public function __construct(private readonly UserService $userService) {}

    public function index(Request $request): JsonResponse
    {
        $users = User::query()
            ->with('role.permissions')
            ->orderBy('name')
            ->paginate($this->perPage($request))
            ->through(fn (User $user): UserResource => new UserResource($user));

        return ApiResponse::paginated($users);
    }

    public function store(StoreUserRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $user = $this->userService->create($request->validated(), $actor);

        return ApiResponse::created(new UserResource($user), 'User created.');
    }

    public function update(UpdateUserRequest $request, User $user): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $user = $this->userService->update($user, $request->validated(), $actor);

        return ApiResponse::success(new UserResource($user), 'User updated.');
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        if ($request->user()?->is($user)) {
            return ApiResponse::error('You cannot delete your own account.', Response::HTTP_CONFLICT);
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $this->userService->delete($user, $actor);

        return ApiResponse::success(message: 'User deleted.');
    }

}
