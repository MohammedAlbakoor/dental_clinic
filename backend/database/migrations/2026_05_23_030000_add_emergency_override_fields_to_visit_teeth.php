<?php

use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (! Schema::hasColumn('visit_teeth', 'is_emergency_override')) {
                $table->boolean('is_emergency_override')->default(false)->after('material_type');
            }

            if (! Schema::hasColumn('visit_teeth', 'emergency_override_reason')) {
                $table->text('emergency_override_reason')->nullable()->after('is_emergency_override');
            }
        });

        $now = now();
        DB::table('permissions')->updateOrInsert(
            ['key' => PermissionKey::VISITS_EMERGENCY_OVERRIDE],
            [
                'label' => 'Visits Emergency Override',
                'group' => 'visits',
                'updated_at' => $now,
                'created_at' => $now,
            ],
        );

        $adminRoleId = DB::table('roles')->where('name', 'Admin')->value('id');
        $permissionId = DB::table('permissions')
            ->where('key', PermissionKey::VISITS_EMERGENCY_OVERRIDE)
            ->value('id');
        if ($adminRoleId && $permissionId) {
            DB::table('role_permission')->updateOrInsert(
                ['role_id' => $adminRoleId, 'permission_id' => $permissionId],
                ['created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (Schema::hasColumn('visit_teeth', 'emergency_override_reason')) {
                $table->dropColumn('emergency_override_reason');
            }

            if (Schema::hasColumn('visit_teeth', 'is_emergency_override')) {
                $table->dropColumn('is_emergency_override');
            }
        });

        $permissionId = DB::table('permissions')
            ->where('key', PermissionKey::VISITS_EMERGENCY_OVERRIDE)
            ->value('id');
        if ($permissionId) {
            DB::table('role_permission')
                ->where('permission_id', $permissionId)
                ->delete();
        }

        DB::table('permissions')
            ->where('key', PermissionKey::VISITS_EMERGENCY_OVERRIDE)
            ->delete();
    }
};
