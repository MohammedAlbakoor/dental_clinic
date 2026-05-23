<?php

namespace Tests\Feature;

use App\Models\Asset;
use App\Models\AssetCategory;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AssetsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_assets_maintenance_and_reports(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $category = AssetCategory::query()->where('code', 'dental_chairs')->firstOrFail();

        $asset = $this->postJson('/api/assets', [
            'branch_id' => 1,
            'category_code' => $category->code,
            'name' => 'Chair 1',
            'serial_number' => 'DC-001',
            'purchase_date' => now()->subYear()->toISOString(),
            'purchase_price' => 10000,
            'warranty_until' => now()->addYear()->toISOString(),
            'location' => 'Room 1',
            'status' => 'active',
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Chair 1')
            ->assertJsonPath('data.annual_depreciation', 2000)
            ->json('data');

        $this->assertDatabaseHas('asset_depreciation', ['asset_id' => $asset['id'], 'amount' => 2000]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'assets.created']);

        $this->postJson("/api/assets/{$asset['uuid']}/maintenance", [
            'scheduled_date' => now()->addDays(7)->toISOString(),
            'cost' => 250,
            'status' => 'scheduled',
            'notes' => 'Quarterly service',
        ])
            ->assertCreated()
            ->assertJsonPath('data.cost', 250)
            ->assertJsonPath('data.status', 'scheduled');

        $this->assertDatabaseHas('assets', ['uuid' => $asset['uuid'], 'status' => 'maintenance']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'asset_maintenance.created']);

        $this->getJson('/api/assets-dashboard')
            ->assertOk()
            ->assertJsonPath('data.total_assets', 1)
            ->assertJsonPath('data.maintenance_assets', 1)
            ->assertJsonPath('data.maintenance_due', 1);

        $this->getJson('/api/asset-reports/assets-list')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $asset['uuid']]);

        $this->getJson('/api/asset-reports/maintenance-due')
            ->assertOk()
            ->assertJsonFragment(['asset_uuid' => $asset['uuid']]);

        $this->getJson('/api/asset-reports/maintenance-costs')
            ->assertOk()
            ->assertJsonPath('data.scheduled_cost', 250);

        $this->getJson('/api/asset-reports/depreciation')
            ->assertOk()
            ->assertJsonFragment(['asset_uuid' => $asset['uuid']]);

        $this->putJson("/api/assets/{$asset['uuid']}", [
            'status' => 'active',
            'sync_version' => 1,
        ])->assertOk();

        $this->putJson("/api/assets/{$asset['uuid']}", [
            'status' => 'broken',
            'sync_version' => 1,
        ])->assertConflict();

        $this->deleteJson("/api/assets/{$asset['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Asset archived.');

        $this->assertSoftDeleted('assets', ['uuid' => $asset['uuid']]);
    }

    public function test_asset_permissions_control_write_routes(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Assets Viewer']);
        $permissionIds = Permission::query()
            ->whereIn('key', [PermissionKey::ASSETS_VIEW])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $asset = Asset::query()->create([
            'name' => 'Viewer Asset',
            'purchase_price' => 100,
            'status' => 'active',
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/assets')->assertOk();
        $this->postJson('/api/assets', [
            'name' => 'Blocked',
        ])->assertForbidden();
        $this->putJson("/api/assets/{$asset->uuid}", [
            'name' => 'Blocked',
        ])->assertForbidden();
        $this->postJson("/api/assets/{$asset->uuid}/maintenance", [
            'scheduled_date' => now()->toISOString(),
        ])->assertForbidden();
    }
}
