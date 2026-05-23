<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('service_pricing_rules', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('service_id')->constrained('services')->cascadeOnDelete();
            $table->string('tooth_type')->nullable()->index();
            $table->unsignedTinyInteger('surface_count')->nullable()->index();
            $table->string('severity')->nullable()->index();
            $table->foreignId('doctor_id')->nullable()->constrained('doctors')->nullOnDelete();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->string('material_type')->nullable()->index();
            $table->decimal('unit_price', 12, 2);
            $table->string('currency', 3)->default('SAR');
            $table->unsignedSmallInteger('priority')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();

            $table->index(['service_id', 'is_active', 'priority'], 'service_pricing_rules_lookup_idx');
        });

        Schema::table('visit_teeth', function (Blueprint $table): void {
            if (! Schema::hasColumn('visit_teeth', 'surface_count')) {
                $table->unsignedTinyInteger('surface_count')->nullable()->after('surface');
            }
            if (! Schema::hasColumn('visit_teeth', 'severity')) {
                $table->string('severity')->nullable()->after('condition_after');
            }
            if (! Schema::hasColumn('visit_teeth', 'material_type')) {
                $table->string('material_type')->nullable()->after('severity');
            }
        });
    }

    public function down(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            foreach (['surface_count', 'severity', 'material_type'] as $column) {
                if (Schema::hasColumn('visit_teeth', $column)) {
                    $table->dropColumn($column);
                }
            }
        });

        Schema::dropIfExists('service_pricing_rules');
    }
};
