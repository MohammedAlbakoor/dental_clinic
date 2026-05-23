<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $this->addAuditColumns();
        $this->deduplicatePaymentReferences();
        $this->addReportingIndexes();
        $this->addPaymentReferenceUniqueConstraint();
        $this->hardenForeignKeys();
        $this->addFinancialChecks();
    }

    public function down(): void
    {
        $this->dropFinancialChecks();
        $this->dropIndexIfExists('payments', 'payments_reference_number_unique');

        foreach ([
            'suppliers' => ['created_by', 'updated_by', 'deleted_by'],
            'invoices' => ['deleted_by'],
            'payments' => ['deleted_by'],
            'expenses' => ['deleted_by'],
            'purchases' => ['deleted_by'],
            'inventory_items' => ['deleted_by'],
        ] as $table => $columns) {
            Schema::table($table, function (Blueprint $blueprint) use ($columns): void {
                foreach ($columns as $column) {
                    if (Schema::hasColumn($blueprint->getTable(), $column)) {
                        $blueprint->dropColumn($column);
                    }
                }
            });
        }
    }

    private function addAuditColumns(): void
    {
        $this->addNullableUserColumn('suppliers', 'created_by');
        $this->addNullableUserColumn('suppliers', 'updated_by');
        $this->addNullableUserColumn('suppliers', 'deleted_by');
        $this->addNullableUserColumn('invoices', 'deleted_by');
        $this->addNullableUserColumn('payments', 'deleted_by');
        $this->addNullableUserColumn('expenses', 'deleted_by');
        $this->addNullableUserColumn('purchases', 'deleted_by');
        $this->addNullableUserColumn('inventory_items', 'deleted_by');
    }

    private function deduplicatePaymentReferences(): void
    {
        $duplicates = DB::table('payments')
            ->select('reference_number')
            ->whereNotNull('reference_number')
            ->groupBy('reference_number')
            ->havingRaw('COUNT(*) > 1')
            ->pluck('reference_number');

        foreach ($duplicates as $reference) {
            $ids = DB::table('payments')
                ->where('reference_number', $reference)
                ->orderBy('id')
                ->pluck('id')
                ->all();

            foreach (array_slice($ids, 1) as $id) {
                DB::table('payments')
                    ->where('id', $id)
                    ->update([
                        'reference_number' => $reference.'-DUP-'.$id,
                        'updated_at' => now(),
                    ]);
            }
        }
    }

    private function addReportingIndexes(): void
    {
        $this->addIndex('invoices', ['status', 'invoice_date'], 'invoices_status_invoice_date_index');
        $this->addIndex('invoices', ['patient_id', 'status'], 'invoices_patient_status_index');
        $this->addIndex('invoices', ['branch_id', 'invoice_date'], 'invoices_branch_invoice_date_index');
        $this->addIndex('payments', ['invoice_id', 'payment_date'], 'payments_invoice_payment_date_index');
        $this->addIndex('payments', ['patient_id', 'payment_date'], 'payments_patient_payment_date_index');
        $this->addIndex('payments', ['branch_id', 'payment_date'], 'payments_branch_payment_date_index');
        $this->addIndex('suppliers', ['status', 'name'], 'suppliers_status_name_index');
        $this->addIndex('purchases', ['status', 'purchase_date'], 'purchases_status_purchase_date_index');
        $this->addIndex('purchases', ['supplier_id', 'status'], 'purchases_supplier_status_index');
        $this->addIndex('purchases', ['supplier_id', 'purchase_date'], 'purchases_supplier_purchase_date_index');
        $this->addIndex('purchase_items', ['purchase_id', 'inventory_item_id'], 'purchase_items_purchase_inventory_index');
        $this->addIndex('inventory_movements', ['inventory_item_id', 'occurred_at'], 'inventory_movements_item_occurred_index');
        $this->addIndex('inventory_movements', ['type', 'occurred_at'], 'inventory_movements_type_occurred_index');
        $this->addIndex('journal_entries', ['type', 'entry_date'], 'journal_entries_type_entry_date_index');
        $this->addIndex('journal_entries', ['created_by', 'entry_date'], 'journal_entries_created_by_entry_date_index');
        $this->addIndex('audit_logs', ['event', 'created_at'], 'audit_logs_event_created_at_index');
        $this->addIndex('audit_logs', ['auditable_type', 'auditable_id', 'created_at'], 'audit_logs_auditable_created_at_index');
        $this->addIndex('audit_logs', ['actor_id', 'created_at'], 'audit_logs_actor_created_at_index');
    }

    private function addPaymentReferenceUniqueConstraint(): void
    {
        Schema::table('payments', function (Blueprint $table): void {
            $table->unique('reference_number', 'payments_reference_number_unique');
        });
    }

    private function hardenForeignKeys(): void
    {
        if (DB::getDriverName() === 'sqlite') {
            return;
        }

        foreach ([
            ['invoices', 'patient_id', 'patients'],
            ['invoice_items', 'invoice_id', 'invoices'],
            ['payments', 'patient_id', 'patients'],
            ['payments', 'invoice_id', 'invoices'],
            ['payments', 'cashbox_id', 'cashboxes'],
            ['payments', 'bank_account_id', 'bank_accounts'],
            ['expenses', 'cashbox_id', 'cashboxes'],
            ['expenses', 'bank_account_id', 'bank_accounts'],
            ['purchases', 'supplier_id', 'suppliers'],
            ['purchase_items', 'purchase_id', 'purchases'],
            ['purchase_items', 'inventory_item_id', 'inventory_items'],
            ['inventory_items', 'supplier_id', 'suppliers'],
            ['inventory_movements', 'inventory_item_id', 'inventory_items'],
            ['supplier_payments', 'purchase_id', 'purchases'],
            ['supplier_payments', 'cashbox_id', 'cashboxes'],
            ['supplier_payments', 'bank_account_id', 'bank_accounts'],
            ['journal_entry_lines', 'journal_entry_id', 'journal_entries'],
        ] as [$table, $column, $references]) {
            $this->replaceForeignWithRestrict($table, $column, $references);
        }
    }

    private function addFinancialChecks(): void
    {
        foreach ([
            ['invoices', 'chk_invoices_money_nonnegative', 'subtotal >= 0 AND discount_value >= 0 AND tax_value >= 0 AND total >= 0 AND paid_amount >= 0 AND remaining_amount >= 0 AND discount_value <= subtotal AND paid_amount <= total', 'NEW.subtotal < 0 OR NEW.discount_value < 0 OR NEW.tax_value < 0 OR NEW.total < 0 OR NEW.paid_amount < 0 OR NEW.remaining_amount < 0 OR NEW.discount_value > NEW.subtotal OR NEW.paid_amount > NEW.total'],
            ['invoice_items', 'chk_invoice_items_money_nonnegative', 'quantity >= 0 AND unit_price >= 0 AND discount_value >= 0 AND tax_value >= 0 AND total >= 0 AND discount_value <= (quantity * unit_price)', 'NEW.quantity < 0 OR NEW.unit_price < 0 OR NEW.discount_value < 0 OR NEW.tax_value < 0 OR NEW.total < 0 OR NEW.discount_value > (NEW.quantity * NEW.unit_price)'],
            ['payments', 'chk_payments_amount_refund_sign', '((is_refund = 1 AND amount <= 0) OR (is_refund = 0 AND amount >= 0)) AND NOT (cashbox_id IS NOT NULL AND bank_account_id IS NOT NULL)', '(NEW.is_refund = 1 AND NEW.amount > 0) OR (NEW.is_refund = 0 AND NEW.amount < 0) OR (NEW.cashbox_id IS NOT NULL AND NEW.bank_account_id IS NOT NULL)'],
            ['expenses', 'chk_expenses_amount_nonnegative', 'amount >= 0 AND NOT (cashbox_id IS NOT NULL AND bank_account_id IS NOT NULL)', 'NEW.amount < 0 OR (NEW.cashbox_id IS NOT NULL AND NEW.bank_account_id IS NOT NULL)'],
            ['suppliers', 'chk_suppliers_balance_nonnegative', 'opening_balance >= 0 AND current_balance >= 0', 'NEW.opening_balance < 0 OR NEW.current_balance < 0'],
            ['purchases', 'chk_purchases_money_nonnegative', 'subtotal >= 0 AND discount_value >= 0 AND tax_value >= 0 AND total >= 0 AND paid_amount >= 0 AND remaining_amount >= 0 AND discount_value <= subtotal AND paid_amount <= total', 'NEW.subtotal < 0 OR NEW.discount_value < 0 OR NEW.tax_value < 0 OR NEW.total < 0 OR NEW.paid_amount < 0 OR NEW.remaining_amount < 0 OR NEW.discount_value > NEW.subtotal OR NEW.paid_amount > NEW.total'],
            ['purchase_items', 'chk_purchase_items_money_nonnegative', 'quantity >= 0 AND unit_price >= 0 AND total >= 0', 'NEW.quantity < 0 OR NEW.unit_price < 0 OR NEW.total < 0'],
            ['inventory_movements', 'chk_inventory_movements_cost_nonnegative', 'balance_after >= 0 AND unit_cost >= 0', 'NEW.balance_after < 0 OR NEW.unit_cost < 0'],
            ['supplier_payments', 'chk_supplier_payments_amount_nonnegative', 'amount >= 0 AND NOT (cashbox_id IS NOT NULL AND bank_account_id IS NOT NULL)', 'NEW.amount < 0 OR (NEW.cashbox_id IS NOT NULL AND NEW.bank_account_id IS NOT NULL)'],
            ['journal_entry_lines', 'chk_journal_lines_debit_credit_valid', 'debit >= 0 AND credit >= 0 AND (debit = 0 OR credit = 0) AND (debit > 0 OR credit > 0)', 'NEW.debit < 0 OR NEW.credit < 0 OR (NEW.debit > 0 AND NEW.credit > 0) OR (NEW.debit = 0 AND NEW.credit = 0)'],
        ] as [$table, $name, $checkExpression, $sqliteInvalidExpression]) {
            $this->addCheck($table, $name, $checkExpression, $sqliteInvalidExpression);
        }
    }

    private function dropFinancialChecks(): void
    {
        foreach ([
            'chk_invoices_money_nonnegative',
            'chk_invoice_items_money_nonnegative',
            'chk_payments_amount_refund_sign',
            'chk_expenses_amount_nonnegative',
            'chk_suppliers_balance_nonnegative',
            'chk_purchases_money_nonnegative',
            'chk_purchase_items_money_nonnegative',
            'chk_inventory_movements_cost_nonnegative',
            'chk_supplier_payments_amount_nonnegative',
            'chk_journal_lines_debit_credit_valid',
        ] as $name) {
            DB::unprepared("DROP TRIGGER IF EXISTS {$name}_insert");
            DB::unprepared("DROP TRIGGER IF EXISTS {$name}_update");
        }
    }

    private function addNullableUserColumn(string $table, string $column): void
    {
        if (Schema::hasColumn($table, $column)) {
            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($column): void {
            $blueprint->unsignedBigInteger($column)->nullable()->index();
        });

        if (DB::getDriverName() !== 'sqlite') {
            Schema::table($table, function (Blueprint $blueprint) use ($table, $column): void {
                $blueprint->foreign($column, "{$table}_{$column}_foreign")
                    ->references('id')
                    ->on('users')
                    ->nullOnDelete();
            });
        }
    }

    private function addIndex(string $table, array $columns, string $name): void
    {
        try {
            Schema::table($table, function (Blueprint $blueprint) use ($columns, $name): void {
                $blueprint->index($columns, $name);
            });
        } catch (Throwable) {
            // Existing installs may already have an equivalent index with a different migration history.
        }
    }

    private function addCheck(string $table, string $name, string $checkExpression, string $sqliteInvalidExpression): void
    {
        if (DB::getDriverName() === 'sqlite') {
            DB::unprepared("CREATE TRIGGER IF NOT EXISTS {$name}_insert BEFORE INSERT ON {$table} WHEN {$sqliteInvalidExpression} BEGIN SELECT RAISE(ABORT, '{$name} violated'); END;");
            DB::unprepared("CREATE TRIGGER IF NOT EXISTS {$name}_update BEFORE UPDATE ON {$table} WHEN {$sqliteInvalidExpression} BEGIN SELECT RAISE(ABORT, '{$name} violated'); END;");

            return;
        }

        DB::statement("ALTER TABLE {$table} ADD CONSTRAINT {$name} CHECK ({$checkExpression})");
    }

    private function replaceForeignWithRestrict(string $table, string $column, string $references): void
    {
        try {
            Schema::table($table, function (Blueprint $blueprint) use ($column): void {
                $blueprint->dropForeign([$column]);
            });
        } catch (Throwable) {
            // Continue so the intended FK can be present on fresh installs and compatible existing DBs.
        }

        Schema::table($table, function (Blueprint $blueprint) use ($table, $column, $references): void {
            $blueprint->foreign($column, "{$table}_{$column}_foreign")
                ->references('id')
                ->on($references)
                ->restrictOnDelete();
        });
    }

    private function dropIndexIfExists(string $table, string $name): void
    {
        try {
            Schema::table($table, function (Blueprint $blueprint) use ($name): void {
                $blueprint->dropIndex($name);
            });
        } catch (Throwable) {
            //
        }
    }
};
