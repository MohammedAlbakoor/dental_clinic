<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dental_chart_item_surfaces', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('dental_chart_item_id')->constrained('dental_chart_items')->cascadeOnDelete();
            $table->string('surface')->index();
            $table->string('condition_code')->nullable()->index();
            $table->string('status')->default('current')->index();
            $table->string('severity')->default('medium')->index();
            $table->text('notes')->nullable();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['dental_chart_item_id', 'surface', 'deleted_at'], 'chart_item_surface_unique');
            $table->index(['dental_chart_item_id', 'surface']);
        });

        Schema::create('clinical_attachments', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->string('tooth_number', 16)->nullable()->index();
            $table->string('dentition_type')->nullable()->index();
            $table->string('surface')->nullable()->index();
            $table->foreignId('dental_chart_item_id')->nullable()->constrained('dental_chart_items')->nullOnDelete();
            $table->foreignId('visit_id')->nullable()->constrained('visits')->nullOnDelete();
            $table->foreignId('treatment_plan_id')->nullable()->constrained('treatment_plans')->nullOnDelete();
            $table->foreignId('treatment_plan_item_id')->nullable()->constrained('treatment_plan_items')->nullOnDelete();
            $table->string('type')->index();
            $table->string('category')->nullable()->index();
            $table->string('title');
            $table->text('notes')->nullable();
            $table->string('original_filename');
            $table->string('stored_filename');
            $table->string('mime_type', 120)->nullable();
            $table->unsignedBigInteger('file_size')->default(0);
            $table->string('storage_disk')->default('local');
            $table->string('storage_path');
            $table->dateTime('taken_at')->nullable()->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'tooth_number', 'created_at']);
            $table->index(['patient_id', 'type', 'created_at']);
        });

        Schema::create('clinical_lab_cases', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->string('tooth_number', 16)->nullable()->index();
            $table->string('dentition_type')->nullable()->index();
            $table->string('surface')->nullable()->index();
            $table->foreignId('dental_chart_item_id')->nullable()->constrained('dental_chart_items')->nullOnDelete();
            $table->foreignId('visit_id')->nullable()->constrained('visits')->nullOnDelete();
            $table->foreignId('treatment_plan_id')->nullable()->constrained('treatment_plans')->nullOnDelete();
            $table->foreignId('treatment_plan_item_id')->nullable()->constrained('treatment_plan_items')->nullOnDelete();
            $table->string('lab_name')->nullable()->index();
            $table->string('work_type')->index();
            $table->string('shade')->nullable();
            $table->dateTime('due_at')->nullable()->index();
            $table->dateTime('delivered_at')->nullable();
            $table->string('status')->default('requested')->index();
            $table->decimal('cost', 12, 2)->default(0);
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'tooth_number', 'status']);
            $table->index(['patient_id', 'due_at']);
        });

        Schema::create('clinical_prescriptions', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->string('tooth_number', 16)->nullable()->index();
            $table->string('dentition_type')->nullable()->index();
            $table->string('surface')->nullable()->index();
            $table->foreignId('dental_chart_item_id')->nullable()->constrained('dental_chart_items')->nullOnDelete();
            $table->foreignId('visit_id')->nullable()->constrained('visits')->nullOnDelete();
            $table->foreignId('treatment_plan_id')->nullable()->constrained('treatment_plans')->nullOnDelete();
            $table->foreignId('treatment_plan_item_id')->nullable()->constrained('treatment_plan_items')->nullOnDelete();
            $table->unsignedBigInteger('doctor_id')->nullable()->index();
            $table->string('prescription_number')->unique();
            $table->text('diagnosis')->nullable();
            $table->text('instructions')->nullable();
            $table->string('status')->default('active')->index();
            $table->dateTime('issued_at')->index();
            $table->dateTime('expires_at')->nullable()->index();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'tooth_number', 'issued_at']);
        });

        Schema::create('clinical_prescription_items', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('clinical_prescription_id')->constrained('clinical_prescriptions')->cascadeOnDelete();
            $table->string('medication_name');
            $table->string('dosage')->nullable();
            $table->string('frequency')->nullable();
            $table->string('duration')->nullable();
            $table->string('quantity')->nullable();
            $table->text('instructions')->nullable();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['clinical_prescription_id', 'medication_name']);
        });

        Schema::create('clinical_notes', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->string('tooth_number', 16)->nullable()->index();
            $table->string('dentition_type')->nullable()->index();
            $table->string('surface')->nullable()->index();
            $table->foreignId('dental_chart_item_id')->nullable()->constrained('dental_chart_items')->nullOnDelete();
            $table->foreignId('visit_id')->nullable()->constrained('visits')->nullOnDelete();
            $table->foreignId('treatment_plan_id')->nullable()->constrained('treatment_plans')->nullOnDelete();
            $table->foreignId('treatment_plan_item_id')->nullable()->constrained('treatment_plan_items')->nullOnDelete();
            $table->string('note_type')->default('clinical')->index();
            $table->string('title')->nullable();
            $table->text('body');
            $table->string('visibility')->default('clinical')->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'tooth_number', 'created_at']);
            $table->index(['patient_id', 'note_type', 'created_at']);
        });

        DB::table('dental_chart_items')
            ->whereNotNull('surface')
            ->orderBy('id')
            ->get()
            ->each(function (object $item): void {
                DB::table('dental_chart_item_surfaces')->insert([
                    'uuid' => (string) Str::uuid(),
                    'dental_chart_item_id' => $item->id,
                    'surface' => $item->surface,
                    'condition_code' => $item->condition_code,
                    'status' => $item->status,
                    'severity' => $item->severity,
                    'notes' => $item->notes,
                    'sync_version' => $item->sync_version ?? 1,
                    'created_at' => $item->created_at,
                    'updated_at' => $item->updated_at,
                ]);
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('clinical_notes');
        Schema::dropIfExists('clinical_prescription_items');
        Schema::dropIfExists('clinical_prescriptions');
        Schema::dropIfExists('clinical_lab_cases');
        Schema::dropIfExists('clinical_attachments');
        Schema::dropIfExists('dental_chart_item_surfaces');
    }
};
