<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (! Schema::hasColumn('visit_teeth', 'treatment_plan_item_id')) {
                $table->foreignId('treatment_plan_item_id')
                    ->nullable()
                    ->after('visit_id')
                    ->constrained('treatment_plan_items')
                    ->nullOnDelete();
            }

            if (! Schema::hasColumn('visit_teeth', 'dental_chart_item_id')) {
                $table->foreignId('dental_chart_item_id')
                    ->nullable()
                    ->after('treatment_plan_item_id')
                    ->constrained('dental_chart_items')
                    ->nullOnDelete();
            }
        });
    }

    public function down(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (Schema::hasColumn('visit_teeth', 'dental_chart_item_id')) {
                $table->dropConstrainedForeignId('dental_chart_item_id');
            }

            if (Schema::hasColumn('visit_teeth', 'treatment_plan_item_id')) {
                $table->dropConstrainedForeignId('treatment_plan_item_id');
            }
        });
    }
};
