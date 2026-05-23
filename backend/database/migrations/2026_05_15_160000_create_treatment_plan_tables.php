<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('treatment_plans', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->unsignedBigInteger('doctor_id')->nullable()->index();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->string('plan_number')->unique();
            $table->string('title')->index();
            $table->text('diagnosis')->nullable();
            $table->text('summary')->nullable();
            $table->string('priority')->default('normal')->index();
            $table->string('status')->default('draft')->index();
            $table->string('approval_status')->default('draft')->index();
            $table->decimal('estimated_total', 12, 2)->default(0);
            $table->unsignedTinyInteger('progress_percent')->default(0);
            $table->dateTime('submitted_at')->nullable()->index();
            $table->dateTime('approved_at')->nullable()->index();
            $table->dateTime('rejected_at')->nullable();
            $table->dateTime('patient_approved_at')->nullable();
            $table->dateTime('completed_at')->nullable();
            $table->text('approval_note')->nullable();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'status']);
            $table->index(['patient_id', 'approval_status']);
        });

        Schema::create('treatment_plan_stages', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('treatment_plan_id')->constrained('treatment_plans')->cascadeOnDelete();
            $table->string('name');
            $table->unsignedSmallInteger('sequence')->default(1);
            $table->string('status')->default('planned')->index();
            $table->dateTime('planned_start_at')->nullable();
            $table->dateTime('planned_end_at')->nullable();
            $table->dateTime('completed_at')->nullable();
            $table->text('notes')->nullable();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();

            $table->index(['treatment_plan_id', 'sequence']);
        });

        Schema::create('treatment_plan_items', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('treatment_plan_id')->constrained('treatment_plans')->cascadeOnDelete();
            $table->foreignId('stage_id')->nullable()->constrained('treatment_plan_stages')->nullOnDelete();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->foreignId('dental_chart_item_id')->nullable()->constrained('dental_chart_items')->nullOnDelete();
            $table->foreignId('visit_id')->nullable()->constrained('visits')->nullOnDelete();
            $table->unsignedBigInteger('service_id')->nullable()->index();
            $table->string('tooth_number', 16)->nullable()->index();
            $table->string('surface')->nullable()->index();
            $table->string('treatment_code')->nullable()->index();
            $table->string('description');
            $table->string('priority')->default('normal')->index();
            $table->string('status')->default('planned')->index();
            $table->decimal('quantity', 10, 2)->default(1);
            $table->decimal('unit_price', 12, 2)->default(0);
            $table->decimal('discount_value', 12, 2)->default(0);
            $table->decimal('tax_value', 12, 2)->default(0);
            $table->decimal('estimated_total', 12, 2)->default(0);
            $table->dateTime('completed_at')->nullable()->index();
            $table->text('notes')->nullable();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['treatment_plan_id', 'status']);
            $table->index(['patient_id', 'tooth_number']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('treatment_plan_items');
        Schema::dropIfExists('treatment_plan_stages');
        Schema::dropIfExists('treatment_plans');
    }
};
