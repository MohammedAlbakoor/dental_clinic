<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('clinical_lab_cases', function (Blueprint $table): void {
            if (! Schema::hasColumn('clinical_lab_cases', 'doctor_id')) {
                $table->foreignId('doctor_id')->nullable()->after('patient_id')->constrained('doctors')->nullOnDelete();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'service_id')) {
                $table->foreignId('service_id')->nullable()->after('treatment_plan_item_id')->constrained('services')->nullOnDelete();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'tooth_numbers')) {
                $table->json('tooth_numbers')->nullable()->after('tooth_number');
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'measurements')) {
                $table->text('measurements')->nullable()->after('shade');
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'sent_at')) {
                $table->dateTime('sent_at')->nullable()->after('measurements')->index();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'received_at')) {
                $table->dateTime('received_at')->nullable()->after('delivered_at')->index();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'fitted_at')) {
                $table->dateTime('fitted_at')->nullable()->after('received_at')->index();
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'doctor_notes')) {
                $table->text('doctor_notes')->nullable()->after('cost');
            }
            if (! Schema::hasColumn('clinical_lab_cases', 'lab_notes')) {
                $table->text('lab_notes')->nullable()->after('doctor_notes');
            }

            $table->index(['doctor_id', 'status', 'due_at'], 'lab_cases_doctor_status_due_idx');
            $table->index(['lab_name', 'status', 'due_at'], 'lab_cases_lab_status_due_idx');
            $table->index(['service_id', 'status'], 'lab_cases_service_status_idx');
        });
    }

    public function down(): void
    {
        Schema::table('clinical_lab_cases', function (Blueprint $table): void {
            $table->dropIndex('lab_cases_doctor_status_due_idx');
            $table->dropIndex('lab_cases_lab_status_due_idx');
            $table->dropIndex('lab_cases_service_status_idx');
            $table->dropConstrainedForeignId('doctor_id');
            $table->dropConstrainedForeignId('service_id');
            $table->dropColumn([
                'tooth_numbers',
                'measurements',
                'sent_at',
                'received_at',
                'fitted_at',
                'doctor_notes',
                'lab_notes',
            ]);
        });
    }
};
