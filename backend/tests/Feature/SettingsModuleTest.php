<?php

namespace Tests\Feature;

use App\Models\EnterpriseSetting;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SettingsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_load_update_and_sync_enterprise_settings(): void
    {
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $this->getJson('/api/settings?branch_id=2')
            ->assertOk()
            ->assertJsonPath('data.effective.clinic.clinic_name', 'Dental Clinic')
            ->assertJsonPath('data.effective.branch.branch_name', 'Main Branch')
            ->assertJsonPath('data.effective.user_preferences.calendar_view', 'week');

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'clinic',
                    'key' => 'clinic_name',
                    'scope_type' => 'clinic',
                    'value' => 'Enterprise Dental Group',
                ],
                [
                    'category' => 'branch',
                    'key' => 'chair_count',
                    'scope_type' => 'branch',
                    'branch_id' => 2,
                    'value' => 6,
                ],
                [
                    'category' => 'user_preferences',
                    'key' => 'calendar_view',
                    'scope_type' => 'user',
                    'value' => 'month',
                ],
            ],
        ])
            ->assertOk()
            ->assertJsonFragment(['key' => 'clinic_name'])
            ->assertJsonFragment(['value' => 'Enterprise Dental Group'])
            ->assertJsonFragment(['value' => 6])
            ->assertJsonFragment(['value' => 'month']);

        $this->assertDatabaseHas('enterprise_settings', [
            'category' => 'clinic',
            'key' => 'clinic_name',
            'scope_key' => 'clinic:default',
            'sync_version' => 2,
        ]);
        $this->assertDatabaseHas('enterprise_settings', [
            'category' => 'branch',
            'key' => 'chair_count',
            'scope_key' => 'branch:2',
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'settings.updated',
            'auditable_type' => EnterpriseSetting::class,
        ]);

        $this->getJson('/api/sync/status?device_id=settings-test')
            ->assertOk()
            ->assertJsonPath('data.registered_entities.0', 'enterprise_settings');
    }

    public function test_user_without_settings_permissions_cannot_access_settings_routes(): void
    {
        $this->seed();
        $user = User::factory()->create(['email' => 'operator@example.com']);
        Sanctum::actingAs($user);

        $this->getJson('/api/settings')->assertForbidden();
        $this->getJson('/api/settings/schema')->assertForbidden();
        $this->getJson('/api/settings/effective')->assertForbidden();

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'theme',
                    'key' => 'compact_mode',
                    'scope_type' => 'user',
                    'value' => true,
                ],
            ],
        ])->assertForbidden();
    }

    public function test_settings_view_permission_can_read_but_not_update_settings(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'Settings Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::SETTINGS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $user = User::factory()->create(['email' => 'settings-viewer@example.com', 'role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->getJson('/api/settings')
            ->assertOk()
            ->assertJsonPath('data.effective.clinic.clinic_name', 'Dental Clinic')
            ->assertJsonPath('data.effective.branch.branch_name', 'Main Branch');

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'clinic',
                    'key' => 'clinic_name',
                    'scope_type' => 'clinic',
                    'value' => 'Blocked Update',
                ],
            ],
        ])->assertForbidden();
    }

    public function test_settings_values_are_validated_against_enterprise_schema(): void
    {
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $this->getJson('/api/settings/schema')
            ->assertOk()
            ->assertJsonPath('data.theme.settings.0.options.0', 'system')
            ->assertJsonPath('data.printer.settings.2.options.0', 'A4');

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'theme',
                    'key' => 'theme_mode',
                    'scope_type' => 'user',
                    'value' => 'sepia',
                ],
            ],
        ])->assertUnprocessable();

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'security',
                    'key' => 'password_min_length',
                    'scope_type' => 'clinic',
                    'value' => 4,
                ],
            ],
        ])->assertUnprocessable();

        $this->putJson('/api/settings', [
            'settings' => [
                [
                    'category' => 'clinic',
                    'key' => 'email',
                    'scope_type' => 'clinic',
                    'value' => 'not-an-email',
                ],
            ],
        ])->assertUnprocessable();
    }
}
