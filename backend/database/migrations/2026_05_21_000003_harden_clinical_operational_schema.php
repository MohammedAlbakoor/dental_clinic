<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $this->addOperationalIndexes();
        $this->hardenForeignKeys();
    }

    public function down(): void
    {
        foreach ([
            ['appointments', 'appt_doctor_status_start_idx'],
            ['appointments', 'appt_branch_status_start_idx'],
            ['appointments', 'appt_patient_start_idx'],
            ['appointments', 'appt_visit_idx'],
            ['visits', 'visits_branch_status_date_idx'],
            ['visits', 'visits_patient_status_date_idx'],
            ['invoices', 'invoices_doctor_date_status_idx'],
            ['invoices', 'invoices_branch_status_date_idx'],
            ['payments', 'payments_branch_method_date_idx'],
            ['payments', 'payments_invoice_amount_idx'],
            ['dental_chart_items', 'dci_doctor_status_idx'],
            ['dental_chart_items', 'dci_visit_idx'],
            ['dental_chart_items', 'dci_plan_item_idx'],
            ['tooth_events', 'tooth_events_visit_idx'],
            ['tooth_events', 'tooth_events_doctor_idx'],
            ['treatment_plans', 'plans_branch_status_idx'],
            ['treatment_plans', 'plans_doctor_status_idx'],
            ['treatment_plan_items', 'plan_items_service_status_idx'],
            ['invoice_items', 'invoice_items_service_idx'],
            ['invoice_items', 'invoice_items_plan_item_idx'],
            ['inventory_items', 'inventory_branch_status_name_idx'],
            ['inventory_items', 'inventory_branch_low_stock_idx'],
            ['purchases', 'purchases_branch_status_date_idx'],
            ['inventory_movements', 'movements_branch_type_date_idx'],
            ['stock_adjustments', 'adjustments_branch_date_idx'],
            ['branch_transfers', 'transfers_from_to_date_idx'],
            ['supplier_payments', 'supplier_payments_branch_date_idx'],
            ['treatment_stock_usages', 'stock_usage_branch_date_idx'],
            ['treatment_stock_usages', 'stock_usage_doctor_date_idx'],
            ['cashboxes', 'cashboxes_branch_status_idx'],
            ['expenses', 'expenses_branch_category_date_idx'],
            ['user_branch', 'user_branch_branch_idx'],
            ['user_doctor_access', 'user_doctor_access_doctor_idx'],
            ['clinical_prescriptions', 'clinical_rx_doctor_issued_idx'],
        ] as [$table, $index]) {
            $this->dropIndexIfExists($table, $index);
        }

        if (DB::getDriverName() === 'sqlite') {
            return;
        }

        foreach ($this->foreignDefinitions() as $definition) {
            $this->dropForeignIfExists($definition['table'], $definition['name']);
        }
    }

    private function addOperationalIndexes(): void
    {
        foreach ([
            ['appointments', ['doctor_id', 'status', 'start_at'], 'appt_doctor_status_start_idx'],
            ['appointments', ['branch_id', 'status', 'start_at'], 'appt_branch_status_start_idx'],
            ['appointments', ['patient_id', 'start_at'], 'appt_patient_start_idx'],
            ['appointments', ['visit_id'], 'appt_visit_idx'],
            ['visits', ['branch_id', 'status', 'visit_date'], 'visits_branch_status_date_idx'],
            ['visits', ['patient_id', 'status', 'visit_date'], 'visits_patient_status_date_idx'],
            ['invoices', ['doctor_id', 'invoice_date', 'status'], 'invoices_doctor_date_status_idx'],
            ['invoices', ['branch_id', 'status', 'invoice_date'], 'invoices_branch_status_date_idx'],
            ['payments', ['branch_id', 'payment_method', 'payment_date'], 'payments_branch_method_date_idx'],
            ['payments', ['invoice_id', 'amount'], 'payments_invoice_amount_idx'],
            ['dental_chart_items', ['doctor_id', 'status', 'created_at'], 'dci_doctor_status_idx'],
            ['dental_chart_items', ['visit_id'], 'dci_visit_idx'],
            ['dental_chart_items', ['treatment_plan_item_id'], 'dci_plan_item_idx'],
            ['tooth_events', ['visit_id', 'created_at'], 'tooth_events_visit_idx'],
            ['tooth_events', ['doctor_id', 'created_at'], 'tooth_events_doctor_idx'],
            ['treatment_plans', ['branch_id', 'status', 'created_at'], 'plans_branch_status_idx'],
            ['treatment_plans', ['doctor_id', 'status', 'created_at'], 'plans_doctor_status_idx'],
            ['treatment_plan_items', ['service_id', 'status'], 'plan_items_service_status_idx'],
            ['invoice_items', ['service_id'], 'invoice_items_service_idx'],
            ['invoice_items', ['treatment_plan_item_id'], 'invoice_items_plan_item_idx'],
            ['inventory_items', ['branch_id', 'status', 'name'], 'inventory_branch_status_name_idx'],
            ['inventory_items', ['branch_id', 'quantity_on_hand', 'minimum_quantity'], 'inventory_branch_low_stock_idx'],
            ['purchases', ['branch_id', 'status', 'purchase_date'], 'purchases_branch_status_date_idx'],
            ['inventory_movements', ['branch_id', 'type', 'occurred_at'], 'movements_branch_type_date_idx'],
            ['stock_adjustments', ['branch_id', 'adjustment_date'], 'adjustments_branch_date_idx'],
            ['branch_transfers', ['from_branch_id', 'to_branch_id', 'transfer_date'], 'transfers_from_to_date_idx'],
            ['supplier_payments', ['branch_id', 'payment_date'], 'supplier_payments_branch_date_idx'],
            ['treatment_stock_usages', ['branch_id', 'usage_date'], 'stock_usage_branch_date_idx'],
            ['treatment_stock_usages', ['doctor_id', 'usage_date'], 'stock_usage_doctor_date_idx'],
            ['cashboxes', ['branch_id', 'status'], 'cashboxes_branch_status_idx'],
            ['expenses', ['branch_id', 'expense_category_id', 'expense_date'], 'expenses_branch_category_date_idx'],
            ['user_branch', ['branch_id'], 'user_branch_branch_idx'],
            ['user_doctor_access', ['doctor_id'], 'user_doctor_access_doctor_idx'],
            ['clinical_prescriptions', ['doctor_id', 'issued_at'], 'clinical_rx_doctor_issued_idx'],
        ] as [$table, $columns, $name]) {
            $this->addIndex($table, $columns, $name);
        }
    }

    private function hardenForeignKeys(): void
    {
        if (DB::getDriverName() === 'sqlite') {
            return;
        }

        foreach ($this->foreignDefinitions() as $definition) {
            $this->addForeignIfClean(...$definition);
        }
    }

    /**
     * @return array<int, array<string, string|bool>>
     */
    private function foreignDefinitions(): array
    {
        return [
            ['table' => 'user_branch', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'user_branch_branch_id_fk', 'nullable' => false, 'on_delete' => 'cascade'],
            ['table' => 'user_doctor_access', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'user_doctor_access_doctor_id_fk', 'nullable' => false, 'on_delete' => 'cascade'],
            ['table' => 'patients', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'patients_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'appointments', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'appointments_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'appointments', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'appointments_doctor_id_fk', 'nullable' => false, 'on_delete' => 'restrict'],
            ['table' => 'appointments', 'column' => 'visit_id', 'references' => 'visits', 'name' => 'appointments_visit_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'visits', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'visits_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'visits', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'visits_doctor_id_fk', 'nullable' => false, 'on_delete' => 'restrict'],
            ['table' => 'cashboxes', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'cashboxes_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'invoices', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'invoices_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'invoices', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'invoices_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'invoice_items', 'column' => 'service_id', 'references' => 'services', 'name' => 'invoice_items_service_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'invoice_items', 'column' => 'treatment_plan_item_id', 'references' => 'treatment_plan_items', 'name' => 'invoice_items_plan_item_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'payments', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'payments_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'expenses', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'expenses_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'inventory_items', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'inventory_items_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'inventory_items', 'column' => 'created_by', 'references' => 'users', 'name' => 'inventory_items_created_by_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'inventory_items', 'column' => 'updated_by', 'references' => 'users', 'name' => 'inventory_items_updated_by_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'inventory_items', 'column' => 'deleted_by', 'references' => 'users', 'name' => 'inventory_items_deleted_by_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'purchases', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'purchases_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'inventory_movements', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'inventory_movements_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'stock_adjustments', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'stock_adjustments_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'branch_transfers', 'column' => 'from_branch_id', 'references' => 'branches', 'name' => 'branch_transfers_from_branch_id_fk', 'nullable' => false, 'on_delete' => 'restrict'],
            ['table' => 'branch_transfers', 'column' => 'to_branch_id', 'references' => 'branches', 'name' => 'branch_transfers_to_branch_id_fk', 'nullable' => false, 'on_delete' => 'restrict'],
            ['table' => 'supplier_payments', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'supplier_payments_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'dental_chart_items', 'column' => 'visit_id', 'references' => 'visits', 'name' => 'dental_chart_items_visit_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'dental_chart_items', 'column' => 'treatment_plan_item_id', 'references' => 'treatment_plan_items', 'name' => 'dental_chart_items_plan_item_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'dental_chart_items', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'dental_chart_items_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'tooth_events', 'column' => 'visit_id', 'references' => 'visits', 'name' => 'tooth_events_visit_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'tooth_events', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'tooth_events_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'treatment_plans', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'treatment_plans_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'treatment_plans', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'treatment_plans_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'treatment_plan_items', 'column' => 'service_id', 'references' => 'services', 'name' => 'treatment_plan_items_service_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'clinical_prescriptions', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'clinical_prescriptions_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'treatment_stock_usages', 'column' => 'doctor_id', 'references' => 'doctors', 'name' => 'treatment_stock_usages_doctor_id_fk', 'nullable' => true, 'on_delete' => 'null'],
            ['table' => 'treatment_stock_usages', 'column' => 'branch_id', 'references' => 'branches', 'name' => 'treatment_stock_usages_branch_id_fk', 'nullable' => true, 'on_delete' => 'null'],
        ];
    }

    private function addIndex(string $table, array $columns, string $name): void
    {
        if (! Schema::hasTable($table) || $this->indexExists($table, $name)) {
            return;
        }

        try {
            Schema::table($table, function (Blueprint $blueprint) use ($columns, $name): void {
                $blueprint->index($columns, $name);
            });
        } catch (Throwable) {
            //
        }
    }

    private function addForeignIfClean(
        string $table,
        string $column,
        string $references,
        string $name,
        bool $nullable,
        string $on_delete,
    ): void {
        if (! Schema::hasTable($table) || ! Schema::hasTable($references) || ! Schema::hasColumn($table, $column)) {
            return;
        }

        if ($nullable) {
            DB::table($table)
                ->whereNotNull($column)
                ->whereNotExists(fn ($query) => $query
                    ->selectRaw('1')
                    ->from($references)
                    ->whereColumn("{$references}.id", "{$table}.{$column}"))
                ->update([$column => null]);
        } elseif ($this->hasOrphans($table, $column, $references)) {
            return;
        }

        try {
            Schema::table($table, function (Blueprint $blueprint) use ($column, $references, $name, $on_delete): void {
                $foreign = $blueprint->foreign($column, $name)
                    ->references('id')
                    ->on($references);

                match ($on_delete) {
                    'cascade' => $foreign->cascadeOnDelete(),
                    'null' => $foreign->nullOnDelete(),
                    default => $foreign->restrictOnDelete(),
                };
            });
        } catch (Throwable) {
            //
        }
    }

    private function hasOrphans(string $table, string $column, string $references): bool
    {
        return DB::table($table)
            ->whereNotNull($column)
            ->whereNotExists(fn ($query) => $query
                ->selectRaw('1')
                ->from($references)
                ->whereColumn("{$references}.id", "{$table}.{$column}"))
            ->exists();
    }

    private function indexExists(string $table, string $name): bool
    {
        if (DB::getDriverName() === 'sqlite') {
            return collect(DB::select("PRAGMA index_list('{$table}')"))
                ->pluck('name')
                ->contains($name);
        }

        try {
            return collect(DB::select('SHOW INDEX FROM '.$table))
                ->pluck('Key_name')
                ->contains($name);
        } catch (Throwable) {
            return false;
        }
    }

    private function dropIndexIfExists(string $table, string $name): void
    {
        if (! Schema::hasTable($table) || ! $this->indexExists($table, $name)) {
            return;
        }

        try {
            Schema::table($table, function (Blueprint $blueprint) use ($name): void {
                $blueprint->dropIndex($name);
            });
        } catch (Throwable) {
            //
        }
    }

    private function dropForeignIfExists(string $table, string $name): void
    {
        if (! Schema::hasTable($table)) {
            return;
        }

        try {
            Schema::table($table, function (Blueprint $blueprint) use ($name): void {
                $blueprint->dropForeign($name);
            });
        } catch (Throwable) {
            //
        }
    }
};
