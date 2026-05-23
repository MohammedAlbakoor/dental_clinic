<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('services', function (Blueprint $table): void {
            $table->string('currency', 3)->default('SAR')->after('default_unit_price');
            $table->string('tooth_type')->nullable()->after('default_duration_minutes')->index();
            $table->unsignedTinyInteger('surface_count')->nullable()->after('tooth_type')->index();
            $table->string('severity')->nullable()->after('surface_count')->index();
            $table->boolean('price_editable')->default(true)->after('severity');
        });

        Schema::table('visit_teeth', function (Blueprint $table): void {
            $table->foreignId('service_id')
                ->nullable()
                ->after('treatment_code')
                ->constrained('services')
                ->nullOnDelete();
            $table->decimal('proposed_unit_price', 12, 2)->nullable()->after('service_id');
        });
    }

    public function down(): void
    {
        Schema::table('visit_teeth', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('service_id');
            $table->dropColumn('proposed_unit_price');
        });

        Schema::table('services', function (Blueprint $table): void {
            $table->dropColumn([
                'currency',
                'tooth_type',
                'surface_count',
                'severity',
                'price_editable',
            ]);
        });
    }
};
