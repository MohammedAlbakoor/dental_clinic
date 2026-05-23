<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BranchContextTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_load_seeded_default_branch(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $this->getJson('/api/branches')
            ->assertOk()
            ->assertJsonPath('data.0.name', 'Main Branch')
            ->assertJsonPath('data.0.code', 'MAIN')
            ->assertJsonPath('data.0.is_default', true);
    }

    public function test_user_branch_scope_returns_assigned_branches_only(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'Branch User']);
        $permission = Permission::query()->where('key', PermissionKey::PATIENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $north = Branch::query()->create([
            'name' => 'North Branch',
            'code' => 'NORTH',
            'status' => 'active',
        ]);
        Branch::query()->create([
            'name' => 'South Branch',
            'code' => 'SOUTH',
            'status' => 'active',
        ]);

        $user = User::factory()->create(['role_id' => $role->id]);
        $user->branches()->sync([$north->id]);
        Sanctum::actingAs($user);

        $this->getJson('/api/branches')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.code', 'NORTH');
    }

    public function test_admin_can_create_branch(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $this->postJson('/api/branches', [
            'name' => 'East Clinic',
            'code' => 'EAST',
            'phone' => '5551000',
            'address' => 'East side',
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'East Clinic')
            ->assertJsonPath('data.code', 'EAST')
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.is_default', false);

        $this->assertDatabaseHas('branches', [
            'name' => 'East Clinic',
            'code' => 'EAST',
            'status' => 'active',
        ]);
    }

    public function test_user_without_branch_manage_permission_cannot_create_branch(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'Reception']);
        $permission = Permission::query()->where('key', PermissionKey::PATIENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->postJson('/api/branches', ['name' => 'Blocked Branch'])
            ->assertForbidden();
    }
}
