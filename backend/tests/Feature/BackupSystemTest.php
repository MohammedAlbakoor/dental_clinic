<?php

namespace Tests\Feature;

use App\Models\BackupRun;
use App\Models\BackupSchedule;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BackupSystemTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_validate_and_restore_manual_backup(): void
    {
        Storage::fake('local');
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $patient = Patient::query()->create([
            'file_number' => 'BCK-001',
            'full_name' => 'Backup Patient',
            'phone' => '+966500007001',
            'status' => 'active',
        ]);

        $backup = $this->postJson('/api/backups', [
            'storage_disk' => 'local',
            'include_attachments' => false,
            'cloud_enabled' => false,
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.validation_status', 'valid')
            ->json('data');

        Storage::disk('local')->assertExists($backup['storage_path']);

        $this->postJson('/api/backups/'.$backup['uuid'].'/validate')
            ->assertOk()
            ->assertJsonPath('data.valid', true)
            ->assertJsonFragment(['patients']);

        $this->postJson('/api/backups/'.$backup['uuid'].'/restore', [
            'mode' => 'merge',
        ])->assertUnprocessable();

        $patient->delete();
        $this->assertSoftDeleted('patients', ['uuid' => $patient->uuid]);

        $this->postJson('/api/backups/'.$backup['uuid'].'/restore', [
            'mode' => 'merge',
            'backup_uuid' => $backup['uuid'],
            'confirm_backup_uuid' => $backup['uuid'],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.type', 'restore');

        $this->assertDatabaseHas('patients', [
            'uuid' => $patient->uuid,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseHas('app_notifications', [
            'type' => 'backup.completed',
            'source_type' => 'backup_run',
            'source_id' => $backup['uuid'],
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'backup.restore.completed',
            'auditable_type' => BackupRun::class,
        ]);
    }

    public function test_admin_can_schedule_and_process_due_backup(): void
    {
        Storage::fake('local');
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $schedule = $this->postJson('/api/backup-schedules', [
            'name' => 'Nightly clinic backup',
            'enabled' => true,
            'frequency' => 'daily',
            'time_of_day' => '02:00',
            'timezone' => 'UTC',
            'target_disk' => 'local',
            'retention_days' => 14,
        ])
            ->assertOk()
            ->assertJsonPath('data.frequency', 'daily')
            ->assertJsonPath('data.retention_days', 14)
            ->json('data');

        BackupSchedule::query()
            ->where('uuid', $schedule['uuid'])
            ->update(['next_run_at' => now()->subMinute()]);

        $this->postJson('/api/backup-schedules/process-due')
            ->assertOk()
            ->assertJsonPath('data.processed', 1);

        $this->getJson('/api/backups?type=scheduled')
            ->assertOk()
            ->assertJsonPath('data.0.status', 'completed')
            ->assertJsonPath('data.0.type', 'scheduled');
    }

    public function test_backup_restore_requires_restore_permission(): void
    {
        Storage::fake('local');
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $backup = $this->postJson('/api/backups', [
            'storage_disk' => 'local',
            'include_attachments' => false,
        ])
            ->assertAccepted()
            ->json('data');

        $role = Role::query()->create(['name' => 'Backup Viewer']);
        $permissions = Permission::query()
            ->whereIn('key', [PermissionKey::BACKUPS_VIEW])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissions);
        $viewer = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($viewer);

        $this->postJson('/api/backups/'.$backup['uuid'].'/restore', [
            'mode' => 'merge',
            'backup_uuid' => $backup['uuid'],
            'confirm_backup_uuid' => $backup['uuid'],
        ])->assertForbidden();
    }
}
