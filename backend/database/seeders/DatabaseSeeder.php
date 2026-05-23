<?php

namespace Database\Seeders;

use App\Models\AssetCategory;
use App\Models\BankAccount;
use App\Models\Branch;
use App\Models\Cashbox;
use App\Models\ExpenseCategory;
use App\Models\InventoryCategory;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $permissions = collect(PermissionKey::all())
            ->mapWithKeys(fn (string $key): array => [
                $key => Permission::query()->updateOrCreate(
                    ['key' => $key],
                    [
                        'label' => str($key)->replace('.', ' ')->title()->toString(),
                        'group' => str($key)->before('.')->toString(),
                    ],
                ),
            ]);

        $adminRole = Role::query()->updateOrCreate(
            ['name' => 'Admin'],
            [
                'description' => 'System administrator with full application access.',
                'is_system' => true,
            ],
        );

        $adminRole->permissions()->sync($permissions->pluck('id')->all());

        $adminEmail = env('ADMIN_EMAIL') ?: 'admin@example.com';
        $adminPassword = env('ADMIN_PASSWORD') ?: 'password';

        $admin = User::query()->updateOrCreate([
            'email' => $adminEmail,
        ], [
            'name' => env('ADMIN_NAME') ?: 'Admin User',
            'phone' => env('ADMIN_PHONE') ?: null,
            'password' => $adminPassword,
            'status' => 'active',
            'role_id' => $adminRole->id,
        ]);

        $mainBranch = Branch::query()->updateOrCreate(
            ['code' => 'MAIN'],
            [
                'name' => 'Main Branch',
                'status' => 'active',
                'is_default' => true,
            ],
        );
        $admin->branches()->syncWithoutDetaching([$mainBranch->id]);

        foreach (config('accounting.expense_categories', []) as $category) {
            ExpenseCategory::query()->updateOrCreate(
                ['code' => $category],
                ['name' => str($category)->replace('_', ' ')->title()->toString()],
            );
        }

        foreach (config('inventory.default_categories', []) as $category) {
            InventoryCategory::query()->updateOrCreate(
                ['code' => $category],
                ['name' => str($category)->replace('_', ' ')->title()->toString()],
            );
        }

        foreach (config('assets.default_categories', []) as $category) {
            AssetCategory::query()->updateOrCreate(
                ['code' => $category],
                ['name' => str($category)->replace('_', ' ')->title()->toString()],
            );
        }

        Cashbox::query()->updateOrCreate(
            ['name' => 'Main Cashbox'],
            ['branch_id' => $mainBranch->id, 'opening_balance' => 0, 'current_balance' => 0, 'status' => 'active'],
        );

        BankAccount::query()->updateOrCreate(
            ['account_name' => 'Main Bank Account'],
            ['bank_name' => 'Clinic Bank', 'account_number' => '000000', 'current_balance' => 0],
        );
    }
}
