<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Auth\LoginRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Auth\AuthService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Validation\Rules\Password as PasswordRule;
use Illuminate\Validation\ValidationException;

class AuthController extends ApiController
{
    public function __construct(private readonly AuthService $authService) {}

    public function login(LoginRequest $request): JsonResponse
    {
        $session = $this->authService->login(
            $request->string('identifier')->toString(),
            $request->string('password')->toString(),
            $request->boolean('remember'),
            $request,
        );

        return ApiResponse::success([
            'token_type' => 'Bearer',
            'access_token' => $session['token'],
            'expires_at' => $session['expires_at']->toISOString(),
            'user' => new UserResource($session['user']),
            'permissions' => $session['user']->permissionKeys()->all(),
        ], 'Logged in.');
    }

    public function logout(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $this->authService->logout($user, $request);

        return ApiResponse::success(message: 'Logged out.');
    }

    public function changePassword(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $data = $request->validate([
            'current_password' => ['required', 'string', 'max:255'],
            'password' => [
                'required',
                'string',
                'confirmed',
                PasswordRule::min(10)->mixedCase()->numbers()->symbols(),
            ],
        ]);

        if (! Hash::check($data['current_password'], $user->password)) {
            throw ValidationException::withMessages([
                'current_password' => ['The current password is incorrect.'],
            ]);
        }

        if (Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages([
                'password' => ['The new password must be different from the current password.'],
            ]);
        }

        $this->authService->changePassword($user, $data['password'], $request);

        return ApiResponse::success(message: 'Password changed.');
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
        ]);

        $status = Password::sendResetLink(['email' => $data['email']]);

        if ($status !== Password::RESET_LINK_SENT && $status !== Password::INVALID_USER) {
            return ApiResponse::error(
                message: __($status),
                status: 422,
                errors: ['email' => [__($status)]],
            );
        }

        return ApiResponse::success(message: 'If the email exists, a password reset link has been sent.');
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'email'],
            'password' => [
                'required',
                'string',
                'confirmed',
                PasswordRule::min(10)->mixedCase()->numbers()->symbols(),
            ],
        ]);

        $status = Password::reset(
            $data,
            function (User $user, string $password): void {
                $user->forceFill([
                    'password' => $password,
                    'remember_token' => Str::random(60),
                ])->save();

                event(new PasswordReset($user));
            },
        );

        if ($status !== Password::PASSWORD_RESET) {
            return ApiResponse::error(
                message: __($status),
                status: 422,
                errors: ['email' => [__($status)]],
            );
        }

        return ApiResponse::success(message: 'Password reset.');
    }

    public function refresh(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $session = $this->authService->refresh($user, $request);

        return ApiResponse::success([
            'token_type' => 'Bearer',
            'access_token' => $session['token'],
            'expires_at' => $session['expires_at']->toISOString(),
        ], 'Token refreshed.');
    }

    public function me(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user()->load('role.permissions');

        return ApiResponse::success([
            'user' => new UserResource($user),
            'permissions' => $user->permissionKeys()->all(),
        ]);
    }
}
