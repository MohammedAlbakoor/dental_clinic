<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('services', function (Blueprint $table): void {
            if (! Schema::hasColumn('services', 'requires_lab_work')) {
                $table->boolean('requires_lab_work')->default(false)->after('price_editable')->index();
            }
        });

        Schema::table('invoice_items', function (Blueprint $table): void {
            if (! Schema::hasColumn('invoice_items', 'clinical_lab_case_id')) {
                $table->foreignId('clinical_lab_case_id')
                    ->nullable()
                    ->after('visit_id')
                    ->constrained('clinical_lab_cases')
                    ->nullOnDelete();
                $table->index('clinical_lab_case_id', 'invoice_items_lab_case_idx');
            }
        });

        if (DB::getDriverName() === 'sqlite') {
            DB::unprepared("CREATE TRIGGER IF NOT EXISTS chk_invoice_items_money_nonnegative_insert BEFORE INSERT ON invoice_items WHEN NEW.quantity < 0 OR NEW.unit_price < 0 OR NEW.discount_value < 0 OR NEW.tax_value < 0 OR NEW.total < 0 OR NEW.discount_value > (NEW.quantity * NEW.unit_price) BEGIN SELECT RAISE(ABORT, 'chk_invoice_items_money_nonnegative violated'); END;");
            DB::unprepared("CREATE TRIGGER IF NOT EXISTS chk_invoice_items_money_nonnegative_update BEFORE UPDATE ON invoice_items WHEN NEW.quantity < 0 OR NEW.unit_price < 0 OR NEW.discount_value < 0 OR NEW.tax_value < 0 OR NEW.total < 0 OR NEW.discount_value > (NEW.quantity * NEW.unit_price) BEGIN SELECT RAISE(ABORT, 'chk_invoice_items_money_nonnegative violated'); END;");
        }
    }

    public function down(): void
    {
        Schema::table('invoice_items', function (Blueprint $table): void {
            if (Schema::hasColumn('invoice_items', 'clinical_lab_case_id')) {
                $table->dropConstrainedForeignId('clinical_lab_case_id');
            }
        });

        Schema::table('services', function (Blueprint $table): void {
            if (Schema::hasColumn('services', 'requires_lab_work')) {
                $table->dropColumn('requires_lab_work');
            }
        });
    }
};
