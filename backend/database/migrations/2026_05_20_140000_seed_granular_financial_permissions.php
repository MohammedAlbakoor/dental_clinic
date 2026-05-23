<?php

use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $now = now();
        foreach (PermissionKey::all() as $key) {
            DB::table('permissions')->updateOrInsert(
                ['key' => $key],
                [
                    'label' => str($key)->replace('.', ' ')->title()->toString(),
                    'group' => str($key)->before('.')->toString(),
                    'updated_at' => $now,
                    'created_at' => $now,
                ],
            );
        }

        $adminRoleId = DB::table('roles')->where('name', 'Admin')->value('id');
        if (! $adminRoleId) {
            return;
        }

        $permissionIds = DB::table('permissions')->pluck('id')->all();
        foreach ($permissionIds as $permissionId) {
            DB::table('role_permission')->updateOrInsert([
                'role_id' => $adminRoleId,
                'permission_id' => $permissionId,
            ], [
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        DB::table('permissions')
            ->whereIn('key', [
                PermissionKey::FINANCE_INVOICES_VOID,
                PermissionKey::FINANCE_INVOICES_EXPORT,
                PermissionKey::FINANCE_PAYMENTS_UPDATE,
                PermissionKey::FINANCE_PAYMENTS_DELETE,
                PermissionKey::FINANCE_PAYMENTS_REFUND,
                PermissionKey::FINANCE_REPORTS_EXPORT,
                PermissionKey::PURCHASES_VOID,
                PermissionKey::SUPPLIERS_DELETE,
                PermissionKey::SUPPLIERS_LEDGER_VIEW,
                PermissionKey::SUPPLIER_PAYMENTS_VOID,
            ])
            ->delete();
    }
};
