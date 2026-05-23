<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('invoices', function (Blueprint $table): void {
            $table->foreignId('visit_id')
                ->nullable()
                ->after('patient_id')
                ->constrained('visits')
                ->nullOnDelete();
        });

        Schema::table('invoice_items', function (Blueprint $table): void {
            $table->foreignId('visit_id')
                ->nullable()
                ->after('treatment_plan_item_id')
                ->constrained('visits')
                ->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('invoice_items', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('visit_id');
        });

        Schema::table('invoices', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('visit_id');
        });
    }
};
