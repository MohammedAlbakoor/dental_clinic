<?php

namespace App\Services\Auth;

use App\Enums\UserStatus;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

final class AuthService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    /**
     * @return array{user: User, token: string, expires_at: Carbon}
     *
     * @throws AuthorizationException
     * @throws ValidationException
     */
    public function login(string $identifier, string $password, bool $remember, Request $request): array
    {
        $user = User::query()
            ->where('email', $identifier)
            ->orWhere('phone', $identifier)
            ->first();

        if (! $user instanceof User || ! Hash::check($password, $user->password)) {
            $this->auditLogService->record(
                new AuditEvent('auth.login_failed', properties: ['identifier' => $identifier]),
                request: $request,
            );

            throw ValidationException::withMessages([
                'identifier' => ['The provided credentials are invalid.'],
            ]);
        }

        if ($user->status !== UserStatus::Active->value) {
            $this->auditLogService->record(
                new AuditEvent('auth.login_blocked', User::class, (string) $user->id, [
                    'status' => $user->status,
                ]),
                $user,
                $request,
            );

            throw new AuthorizationException('This user account is not active.');
        }

        $expiresAt = now()->addDays($remember ? 30 : 1);
        $token = $user->createToken('desktop-session', ['*'], $expiresAt)->plainTextToken;

        $user->forceFill([
            'last_login_at' => now(),
            'last_login_ip' => $request->ip(),
        ])->save();

        $this->auditLogService->record(
            new AuditEvent('auth.login', User::class, (string) $user->id),
            $user,
            $request,
        );

        return [
            'user' => $user->refresh()->load('role.permissions'),
            'token' => $token,
            'expires_at' => $expiresAt,
        ];
    }

    public function logout(User $user, Request $request): void
    {
        $user->currentAccessToken()?->delete();

        $this->auditLogService->record(
            new AuditEvent('auth.logout', User::class, (string) $user->id),
            $user,
            $request,
        );
    }

    public function changePassword(User $user, string $password, Request $request): void
    {
        $currentToken = $user->currentAccessToken();

        $user->forceFill([
            'password' => $password,
        ])->save();

        if ($currentToken !== null) {
            $user->tokens()
                ->where('id', '!=', $currentToken->id)
                ->delete();
        }

        $this->auditLogService->record(
            new AuditEvent('auth.password_changed', User::class, (string) $user->id),
            $user,
            $request,
        );
    }

    /**
     * @return array{token: string, expires_at: Carbon}
     */
    public function refresh(User $user, Request $request): array
    {
        $user->currentAccessToken()?->delete();

        $expiresAt = now()->addDay();
        $token = $user->createToken('desktop-session', ['*'], $expiresAt)->plainTextToken;

        $this->auditLogService->record(
            new AuditEvent('auth.refresh', User::class, (string) $user->id),
            $user,
            $request,
        );

        return [
            'token' => $token,
            'expires_at' => $expiresAt,
        ];
    }
}
