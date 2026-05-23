<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('clinical_lab_cases', function (Blueprint $table): void {
            if (! Schema::hasColumn('clinical_lab_cases', 'lab_supplier_id')) {
                $table->foreignId('lab_supplier_id')->nullable()->constrained('suppliers')->nullOnDelete();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'lab_purchase_id')) {
                $table->foreignId('lab_purchase_id')->nullable()->constrained('purchases')->nullOnDelete();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'expected_lab_cost')) {
                $table->decimal('expected_lab_cost', 12, 2)->default(0);
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'actual_lab_cost')) {
                $table->decimal('actual_lab_cost', 12, 2)->default(0);
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'lab_supplier_invoice_number')) {
                $table->string('lab_supplier_invoice_number')->nullable()->index();
            }

            $table->index(['lab_supplier_id', 'status'], 'lab_cases_supplier_status_idx');
            $table->index(['lab_purchase_id', 'actual_lab_cost'], 'lab_cases_purchase_cost_idx');
        });
    }

    public function down(): void
    {
        Schema::table('clinical_lab_cases', function (Blueprint $table): void {
            $table->dropIndex('lab_cases_supplier_status_idx');
            $table->dropIndex('lab_cases_purchase_cost_idx');
            $table->dropConstrainedForeignId('lab_supplier_id');
            $table->dropConstrainedForeignId('lab_purchase_id');
            $table->dropColumn([
                'expected_lab_cost',
                'actual_lab_cost',
                'lab_supplier_invoice_number',
            ]);
        });
    }
};
