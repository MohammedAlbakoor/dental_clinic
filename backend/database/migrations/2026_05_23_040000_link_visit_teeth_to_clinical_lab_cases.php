<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (! Schema::hasColumn('visit_teeth', 'clinical_lab_case_id')) {
                $table->foreignId('clinical_lab_case_id')
                    ->nullable()
                    ->after('dental_chart_item_id')
                    ->constrained('clinical_lab_cases')
                    ->nullOnDelete();
                $table->index('clinical_lab_case_id', 'visit_teeth_lab_case_idx');
            }
        });
    }

    public function down(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (Schema::hasColumn('visit_teeth', 'clinical_lab_case_id')) {
                $table->dropConstrainedForeignId('clinical_lab_case_id');
            }
        });
    }
};
