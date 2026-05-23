<?php

namespace Tests\Feature;

use App\Enums\UserStatus;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_database_seeder_creates_default_admin_with_full_permissions(): void
    {
        $this->seed();

        $admin = User::query()
            ->with('role.permissions')
            ->where('email', 'admin@example.com')
            ->firstOrFail();

        $this->assertSame('Admin', $admin->role?->name);
        $this->assertTrue($admin->role?->is_system);
        $this->assertNotSame('password', $admin->password);
        $this->assertTrue(Hash::check('password', $admin->password));
        $this->assertEqualsCanonicalizing(
            PermissionKey::all(),
            $admin->permissionKeys()->all(),
        );

        $this->postJson('/api/auth/login', [
            'identifier' => 'admin@example.com',
            'password' => 'password',
        ])
            ->assertOk()
            ->assertJsonPath('data.user.email', 'admin@example.com')
            ->assertJsonPath('success', true);
    }

    public function test_admin_can_login_fetch_profile_and_logout(): void
    {
        $this->seed();

        $login = $this->postJson('/api/auth/login', [
            'identifier' => 'admin@example.com',
            'password' => 'password',
            'remember' => true,
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.email', 'admin@example.com')
            ->assertJsonStructure([
                'data' => [
                    'access_token',
                    'expires_at',
                    'user' => ['id', 'uuid', 'name', 'email', 'status', 'role', 'permissions'],
                    'permissions',
                ],
            ]);

        $token = $login->json('data.access_token');

        $me = $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/auth/me')
            ->assertOk()
            ->assertJsonPath('data.user.email', 'admin@example.com');

        $this->assertContains('users.manage', $me->json('data.permissions'));

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/auth/logout')
            ->assertOk()
            ->assertJsonPath('message', 'Logged out.');

        $this->assertDatabaseHas('audit_logs', ['event' => 'auth.login']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'auth.logout']);
    }

    public function test_inactive_user_cannot_login(): void
    {
        User::factory()->create([
            'email' => 'inactive@example.com',
            'status' => UserStatus::Inactive->value,
        ]);

        $this->postJson('/api/auth/login', [
            'identifier' => 'inactive@example.com',
            'password' => 'password',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);

        $this->assertDatabaseHas('audit_logs', ['event' => 'auth.login_blocked']);
    }

    public function test_inactive_authenticated_user_token_is_denied(): void
    {
        $user = User::factory()->create([
            'status' => UserStatus::Inactive->value,
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/auth/me')
            ->assertForbidden()
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'This user account is not active.');
    }

    public function test_authenticated_user_can_change_password(): void
    {
        $user = User::factory()->create([
            'password' => Hash::make('OldPass!123'),
            'status' => UserStatus::Active->value,
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/auth/change-password', [
            'current_password' => 'OldPass!123',
            'password' => 'NewPass!1234',
            'password_confirmation' => 'NewPass!1234',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Password changed.');

        $user->refresh();

        $this->assertTrue(Hash::check('NewPass!1234', $user->password));
        $this->assertFalse(Hash::check('OldPass!123', $user->password));
        $this->assertDatabaseHas('audit_logs', ['event' => 'auth.password_changed']);
    }

    public function test_change_password_requires_current_password_and_strong_confirmation(): void
    {
        $user = User::factory()->create([
            'password' => Hash::make('OldPass!123'),
            'status' => UserStatus::Active->value,
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/auth/change-password', [
            'current_password' => 'wrong-password',
            'password' => 'NewPass!1234',
            'password_confirmation' => 'NewPass!1234',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('current_password');

        $this->postJson('/api/auth/change-password', [
            'current_password' => 'OldPass!123',
            'password' => 'weakpass',
            'password_confirmation' => 'different',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['password']);

        $user->refresh();
        $this->assertTrue(Hash::check('OldPass!123', $user->password));
    }

    public function test_password_reset_token_can_set_new_strong_password(): void
    {
        $user = User::factory()->create([
            'email' => 'reset@example.com',
            'password' => Hash::make('OldPass!123'),
            'status' => UserStatus::Active->value,
        ]);
        $token = Password::createToken($user);

        $this->postJson('/api/auth/reset-password', [
            'email' => 'reset@example.com',
            'token' => $token,
            'password' => 'ResetPass!123',
            'password_confirmation' => 'ResetPass!123',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Password reset.');

        $this->assertTrue(Hash::check('ResetPass!123', $user->refresh()->password));
    }

    public function test_forgot_password_response_does_not_reveal_account_existence(): void
    {
        $this->postJson('/api/auth/forgot-password', [
            'email' => 'missing-reset@example.com',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'If the email exists, a password reset link has been sent.');
    }

    public function test_authentication_routes_are_rate_limited(): void
    {
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/auth/login', [
                'identifier' => 'limited@example.com',
                'password' => 'wrong-password',
            ])->assertUnprocessable();
        }

        $this->postJson('/api/auth/login', [
            'identifier' => 'limited@example.com',
            'password' => 'wrong-password',
        ])->assertStatus(429);

        for ($attempt = 0; $attempt < 3; $attempt++) {
            $this->postJson('/api/auth/forgot-password', [
                'email' => 'limited-reset@example.com',
            ])->assertOk();
        }

        $this->postJson('/api/auth/forgot-password', [
            'email' => 'limited-reset@example.com',
        ])->assertStatus(429);
    }

    public function test_users_management_routes_require_users_manage_permission(): void
    {
        $user = User::factory()->create();

        Sanctum::actingAs($user);

        $this->getJson('/api/users')
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_admin_can_manage_roles_users_and_permissions(): void
    {
        $this->seed();

        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();

        Sanctum::actingAs($admin);

        $this->getJson('/api/permissions')
            ->assertOk()
            ->assertJsonFragment(['key' => 'users.manage']);

        $role = $this->postJson('/api/roles', [
            'name' => 'Reception',
            'description' => 'Front desk access',
            'permissions' => ['appointments.view'],
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Reception')
            ->json('data');

        $createdUser = $this->postJson('/api/users', [
            'name' => 'Reception User',
            'email' => 'reception@example.com',
            'password' => 'password',
            'status' => UserStatus::Active->value,
            'role_id' => $role['id'],
        ])
            ->assertCreated()
            ->assertJsonPath('data.email', 'reception@example.com');

        $this->assertContains('appointments.view', $createdUser->json('data.permissions'));

        $this->assertDatabaseHas('audit_logs', ['event' => 'roles.created']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'users.created']);
    }
}
