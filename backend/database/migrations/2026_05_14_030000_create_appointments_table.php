<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('appointments', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->unsignedBigInteger('clinic_id')->nullable()->index();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->foreignId('patient_id')->nullable()->constrained()->nullOnDelete();
            $table->unsignedBigInteger('doctor_id')->index();
            $table->unsignedBigInteger('chair_id')->nullable()->index();
            $table->unsignedBigInteger('visit_id')->nullable()->index();
            $table->string('title');
            $table->string('appointment_type')->default('consultation')->index();
            $table->dateTime('start_at')->index();
            $table->dateTime('end_at')->index();
            $table->string('status')->default('new')->index();
            $table->string('confirmation_status')->default('pending')->index();
            $table->string('color', 24)->nullable();
            $table->text('notes')->nullable();
            $table->text('internal_notes')->nullable();
            $table->dateTime('reminder_at')->nullable()->index();
            $table->boolean('is_waiting_list')->default(false)->index();
            $table->boolean('is_emergency')->default(false)->index();
            $table->string('repeat_rule')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();
            $table->unsignedInteger('sync_version')->default(1);

            $table->index(['doctor_id', 'start_at', 'end_at']);
            $table->index(['chair_id', 'start_at', 'end_at']);
            $table->index(['branch_id', 'start_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('appointments');
    }
};
