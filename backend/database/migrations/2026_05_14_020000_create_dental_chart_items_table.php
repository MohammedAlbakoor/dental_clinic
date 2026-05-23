<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dental_chart_items', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained()->cascadeOnDelete();
            $table->string('tooth_number', 8)->index();
            $table->string('dentition_type')->index();
            $table->string('surface')->nullable()->index();
            $table->string('condition_code')->index();
            $table->string('status')->default('current')->index();
            $table->string('severity')->default('medium')->index();
            $table->string('color', 24);
            $table->text('notes')->nullable();
            $table->unsignedBigInteger('visit_id')->nullable()->index();
            $table->unsignedBigInteger('treatment_plan_item_id')->nullable()->index();
            $table->unsignedBigInteger('doctor_id')->nullable()->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'dentition_type', 'tooth_number']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('dental_chart_items');
    }
};
