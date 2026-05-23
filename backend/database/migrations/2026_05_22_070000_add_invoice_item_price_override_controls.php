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
        Schema::table('invoice_items', function (Blueprint $table): void {
            if (! Schema::hasColumn('invoice_items', 'catalog_unit_price')) {
                $table->decimal('catalog_unit_price', 12, 2)->nullable()->after('unit_price');
            }
            if (! Schema::hasColumn('invoice_items', 'price_override_reason')) {
                $table->text('price_override_reason')->nullable()->after('catalog_unit_price');
            }
        });

        $now = now();
        DB::table('permissions')->updateOrInsert(
            ['key' => PermissionKey::FINANCE_PRICES_OVERRIDE],
            [
                'label' => 'Finance Prices Override',
                'group' => 'finance',
                'updated_at' => $now,
                'created_at' => $now,
            ],
        );

        $adminRoleId = DB::table('roles')->where('name', 'Admin')->value('id');
        $permissionId = DB::table('permissions')->where('key', PermissionKey::FINANCE_PRICES_OVERRIDE)->value('id');
        if ($adminRoleId && $permissionId) {
            DB::table('role_permission')->updateOrInsert(
                ['role_id' => $adminRoleId, 'permission_id' => $permissionId],
                ['created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        Schema::table('invoice_items', function (Blueprint $table): void {
            if (Schema::hasColumn('invoice_items', 'price_override_reason')) {
                $table->dropColumn('price_override_reason');
            }
            if (Schema::hasColumn('invoice_items', 'catalog_unit_price')) {
                $table->dropColumn('catalog_unit_price');
            }
        });

        DB::table('permissions')
            ->where('key', PermissionKey::FINANCE_PRICES_OVERRIDE)
            ->delete();
    }
};
